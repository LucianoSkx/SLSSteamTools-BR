// Unit tests for the pure path/hex helpers extracted from cloud_storage.cpp.
#include "cloud_paths.h"

#include <cstdio>
#include <string>
#include <vector>

using namespace CloudStorage;

static int failures = 0;

#define CHECK(cond, label) do { \
    bool ok_ = (cond); \
    std::printf("%s: %s\n", ok_ ? "ok" : "FAIL", label); \
    if (!ok_) ++failures; \
} while (0)

int main() {
    CHECK(ShaToHex({0xde, 0xad, 0xbe, 0xef}) == "deadbeef", "ShaToHex encodes lowercase hex");
    CHECK(ShaToHex({}) == "", "ShaToHex of empty vector is empty");

    uint32_t u = 0;
    CHECK(ParseU32("123", u) && u == 123, "ParseU32 accepts digits");
    CHECK(!ParseU32("12x", u), "ParseU32 rejects non-digits");
    CHECK(!ParseU32("", u), "ParseU32 rejects empty");
    CHECK(!ParseU32("4294967296", u), "ParseU32 rejects uint32 overflow");
    CHECK(ParseU32("4294967295", u) && u == 4294967295u, "ParseU32 accepts uint32 max");

    const std::string sha = "0123456789abcdef0123456789abcdef01234567";
    CHECK(CloudBlobPathByNameAndSHA(7, 42, "save.sav", sha) == "7/42/blobs/save.sav/" + sha,
          "CloudBlobPathByNameAndSHA builds CAS path");
    CHECK(CloudBlobPathBySHA(7, 42, sha) == "7/42/blobs/" + sha,
          "CloudBlobPathBySHA builds legacy CAS path");
    CHECK(CloudBlobPath(7, 42, "save.sav") == "7/42/blobs/save.sav",
          "CloudBlobPath builds filename path");
    CHECK(CloudStagedBlobPath(7, 42, 9, "a.sav") == "7/42/staging/9/blobs/a.sav",
          "CloudStagedBlobPath builds staged path");
    CHECK(CloudMetadataPath(7, 42, "manifest.cloudredirect") == "7/42/manifest.cloudredirect",
          "CloudMetadataPath joins account/app/name");

    uint32_t acct = 0, app = 0;
    std::string name;
    CHECK(ParseCloudBlobPath("7/42/blobs/save.sav/" + sha, acct, app, name) &&
          acct == 7 && app == 42 && name == "save.sav",
          "ParseCloudBlobPath strips SHA leaf");
    CHECK(ParseCloudBlobPath("7/42/blobs/save.sav", acct, app, name) && name == "save.sav",
          "ParseCloudBlobPath keeps legacy filename");
    CHECK(ParseCloudBlobPath("7/42/blobs/" + sha, acct, app, name) && name == sha,
          "ParseCloudBlobPath keeps bare SHA as filename");
    CHECK(!ParseCloudBlobPath("7/42/nope/save.sav", acct, app, name),
          "ParseCloudBlobPath rejects non-blob path");
    CHECK(!ParseCloudBlobPath("x/42/blobs/a.sav", acct, app, name),
          "ParseCloudBlobPath rejects non-numeric account");

    uint64_t batch = 0;
    CHECK(ParseCloudStagedBlobPath("7/42/staging/9/blobs/a.sav", acct, app, batch, name) &&
          acct == 7 && app == 42 && batch == 9 && name == "a.sav",
          "ParseCloudStagedBlobPath parses staged path");
    CHECK(!ParseCloudStagedBlobPath("7/42/blobs/a.sav", acct, app, batch, name),
          "ParseCloudStagedBlobPath rejects non-staged path");

    CHECK(CanonicalizeInternalMetadataName("Playtime.bin") == ".cloudredirect/Playtime.bin",
          "Canonicalize maps legacy playtime name");
    CHECK(CanonicalizeInternalMetadataName("UserGameStats.bin") == ".cloudredirect/UserGameStats.bin",
          "Canonicalize maps legacy stats name");
    CHECK(CanonicalizeInternalMetadataName("other.bin") == "other.bin",
          "Canonicalize leaves other names alone");

    uint32_t metaApp = 0;
    CHECK(TryExtractAccountMetadataAppId("7/0/blobs/Playtime/123.bin", 7, metaApp) && metaApp == 123,
          "TryExtractAccountMetadataAppId reads Playtime app id");
    CHECK(TryExtractAccountMetadataAppId("7/0/blobs/UserGameStats/55.bin", 7, metaApp) && metaApp == 55,
          "TryExtractAccountMetadataAppId reads UserGameStats app id");
    CHECK(!TryExtractAccountMetadataAppId("7/0/blobs/Playtime/0.bin", 7, metaApp),
          "TryExtractAccountMetadataAppId rejects account scope");
    CHECK(!TryExtractAccountMetadataAppId("8/0/blobs/Playtime/123.bin", 7, metaApp),
          "TryExtractAccountMetadataAppId rejects other account");

    std::printf("%s\n", failures == 0 ? "cloud_paths tests passed" : "cloud_paths tests FAILED");
    return failures == 0 ? 0 : 1;
}

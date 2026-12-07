#include "cloud_paths.h"
#include "cloud_metadata_paths.h"

#include <cstdio>
#include <cstring>
#include <limits>

namespace CloudStorage {

std::string ShaToHex(const std::vector<uint8_t>& sha) {
    std::string hex;
    hex.reserve(sha.size() * 2);
    for (uint8_t b : sha) {
        char buf[3];
        snprintf(buf, sizeof(buf), "%02x", b);
        hex += buf;
    }
    return hex;
}

bool ParseU32(const std::string& s, uint32_t& out) {
    if (s.empty()) return false;
    for (char c : s) {
        if (c < '0' || c > '9') return false;
    }
    try {
        unsigned long long v = std::stoull(s);
        if (v > (std::numeric_limits<uint32_t>::max)()) return false;
        out = static_cast<uint32_t>(v);
        return true;
    } catch (...) { return false; }
}

std::string CloudBlobPathByNameAndSHA(uint32_t accountId, uint32_t appId,
                                      const std::string& filename,
                                      const std::string& shaHex) {
    return std::to_string(accountId) + "/" + std::to_string(appId) +
           "/blobs/" + filename + "/" + shaHex;
}

std::string CloudBlobPathBySHA(uint32_t accountId, uint32_t appId,
                               const std::string& shaHex) {
    return std::to_string(accountId) + "/" + std::to_string(appId) +
           "/blobs/" + shaHex;
}

std::string CloudBlobPath(uint32_t accountId, uint32_t appId,
                          const std::string& filename) {
    return std::to_string(accountId) + "/" + std::to_string(appId) +
           "/blobs/" + filename;
}

std::string CloudStagedBlobPath(uint32_t accountId, uint32_t appId,
                                uint64_t batchId, const std::string& filename) {
    return std::to_string(accountId) + "/" + std::to_string(appId) +
           "/staging/" + std::to_string(batchId) + "/blobs/" + filename;
}

bool TryExtractAccountMetadataAppId(const std::string& path,
                                    uint32_t accountId,
                                    uint32_t& appId) {
    std::string prefix = std::to_string(accountId) + "/" +
        std::to_string(CloudIntercept::kAccountScopeAppId) + "/blobs/";
    if (path.rfind(prefix, 0) != 0) return false;

    std::string name = path.substr(prefix.size());
    const char* dirs[] = { "UserGameStats/", "Playtime/" };
    for (const char* dir : dirs) {
        size_t dirLen = strlen(dir);
        if (name.rfind(dir, 0) != 0) continue;
        std::string leaf = name.substr(dirLen);
        const std::string ext = ".bin";
        if (leaf.size() <= ext.size() || leaf.substr(leaf.size() - ext.size()) != ext) return false;
        if (!ParseU32(leaf.substr(0, leaf.size() - ext.size()), appId)) return false;
        return appId != CloudIntercept::kAccountScopeAppId;
    }
    return false;
}

bool ParseCloudBlobPath(const std::string& cloudPath,
                        uint32_t& accountId, uint32_t& appId,
                        std::string& filename) {
    size_t p1 = cloudPath.find('/');
    if (p1 == std::string::npos || p1 == 0) return false;
    size_t p2 = cloudPath.find('/', p1 + 1);
    if (p2 == std::string::npos || p2 == p1 + 1) return false;
    const std::string kBlobs = "/blobs/";
    if (cloudPath.compare(p2, kBlobs.size(), kBlobs) != 0) return false;
    size_t fileStart = p2 + kBlobs.size();
    if (fileStart >= cloudPath.size()) return false;

    if (!ParseU32(cloudPath.substr(0, p1), accountId)) return false;
    if (!ParseU32(cloudPath.substr(p1 + 1, p2 - p1 - 1), appId)) return false;
    std::string rest = cloudPath.substr(fileStart);
    if (rest.empty()) return false;

    // Canonical: blobs/{filename}/{sha}. Strip SHA leaf if present.
    size_t lastSlash = rest.rfind('/');
    if (lastSlash != std::string::npos && lastSlash + 1 < rest.size()) {
        std::string leaf = rest.substr(lastSlash + 1);
        if (leaf.size() == 40 &&
            leaf.find_first_not_of("0123456789abcdef") == std::string::npos) {
            filename = rest.substr(0, lastSlash);
            return !filename.empty();
        }
    }
    filename = std::move(rest);
    return true;
}

bool ParseCloudStagedBlobPath(const std::string& cloudPath,
                              uint32_t& accountId, uint32_t& appId,
                              uint64_t& batchId,
                              std::string& filename) {
    size_t p1 = cloudPath.find('/');
    if (p1 == std::string::npos || p1 == 0) return false;
    size_t p2 = cloudPath.find('/', p1 + 1);
    if (p2 == std::string::npos || p2 == p1 + 1) return false;
    const std::string staging = "/staging/";
    if (cloudPath.compare(p2, staging.size(), staging) != 0) return false;
    size_t batchStart = p2 + staging.size();
    size_t batchEnd = cloudPath.find('/', batchStart);
    if (batchEnd == std::string::npos || batchEnd == batchStart) return false;
    const std::string blobs = "/blobs/";
    if (cloudPath.compare(batchEnd, blobs.size(), blobs) != 0) return false;
    size_t fileStart = batchEnd + blobs.size();
    if (fileStart >= cloudPath.size()) return false;

    if (!ParseU32(cloudPath.substr(0, p1), accountId)) return false;
    if (!ParseU32(cloudPath.substr(p1 + 1, p2 - p1 - 1), appId)) return false;
    try {
        batchId = std::stoull(cloudPath.substr(batchStart, batchEnd - batchStart));
    } catch (...) {
        return false;
    }
    filename = cloudPath.substr(fileStart);
    return !filename.empty();
}

std::string CloudMetadataPath(uint32_t accountId, uint32_t appId,
                              const std::string& name) {
    return std::to_string(accountId) + "/" + std::to_string(appId) + "/" + name;
}

std::string CanonicalizeInternalMetadataName(std::string_view filename) {
    if (filename == CloudIntercept::kLegacyPlaytimeMetadataPath) {
        return CloudIntercept::kPlaytimeMetadataPath;
    }
    if (filename == CloudIntercept::kLegacyStatsMetadataPath) {
        return CloudIntercept::kStatsMetadataPath;
    }
    return std::string(filename);
}

} // namespace CloudStorage

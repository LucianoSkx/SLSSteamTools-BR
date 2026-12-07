#pragma once
// Path/hex helpers for CloudRedirect's cloud layout. Pure functions, no state.

#include <cstdint>
#include <string>
#include <string_view>
#include <vector>

namespace CloudStorage {

// Hex-encode a SHA1 as a 40-char lowercase hex string.
std::string ShaToHex(const std::vector<uint8_t>& sha);

bool ParseU32(const std::string& s, uint32_t& out);

// CAS blob path: "{accountId}/{appId}/blobs/{filename}/{sha1hex}"
std::string CloudBlobPathByNameAndSHA(uint32_t accountId, uint32_t appId,
                                      const std::string& filename,
                                      const std::string& shaHex);

// Legacy CAS path: "{account}/{app}/blobs/{sha1hex}" (migration read-only)
std::string CloudBlobPathBySHA(uint32_t accountId, uint32_t appId,
                               const std::string& shaHex);

// Filename-addressed path, used for account-scope metadata (appId=0) and
// pre-CAS legacy blobs: "{accountId}/{appId}/blobs/{filename}"
std::string CloudBlobPath(uint32_t accountId, uint32_t appId,
                          const std::string& filename);

std::string CloudStagedBlobPath(uint32_t accountId, uint32_t appId,
                                uint64_t batchId, const std::string& filename);

// True when path is "{accountId}/0/blobs/{UserGameStats|Playtime}/{appId}.bin".
bool TryExtractAccountMetadataAppId(const std::string& path,
                                    uint32_t accountId, uint32_t& appId);

// Extract logical filename from a blob path, stripping the SHA leaf for
// canonical paths. Returns the trailing component as-is for legacy layouts.
bool ParseCloudBlobPath(const std::string& cloudPath,
                        uint32_t& accountId, uint32_t& appId,
                        std::string& filename);

bool ParseCloudStagedBlobPath(const std::string& cloudPath,
                              uint32_t& accountId, uint32_t& appId,
                              uint64_t& batchId, std::string& filename);

std::string CloudMetadataPath(uint32_t accountId, uint32_t appId,
                              const std::string& name);

std::string CanonicalizeInternalMetadataName(std::string_view filename);

} // namespace CloudStorage

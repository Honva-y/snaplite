# Honva Developer ID 自签名证书。发布时按指纹和应用标识验证。
readonly HONVA_CERT=8A24FBA7A1714D1EE152AB5D317A8857D7376B6C

verify_release_identity() {
    codesign --verify --deep --strict --all-architectures \
        -R="identifier \"com.honva.snaplite\" and certificate leaf = H\"$HONVA_CERT\"" "$1"
}

// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title Digital Certificate Verification - Final Project P16
/// @notice Registri hash SHA-256 sertifikat; dokumen asli disimpan off-chain.
/// @dev Gunakan Remix VM atau testnet dengan akun latihan, bukan mainnet.
/// Kode rancangan untuk pembelajaran, disusun dengan bantuan ChatGPT.
contract DigitalCertificateVerification {
    enum Status { NotRegistered, Valid, Revoked }

    struct Certificate {
        address issuer;
        uint256 issuedAt;
        uint256 revokedAt;
        bool revoked;
    }

    address public immutable owner;
    mapping(address => bool) public issuers;
    mapping(bytes32 => Certificate) private certificates;
    uint256 public totalIssued;
    uint256 public totalRevoked;

    error NotOwner();
    error NotAuthorizedIssuer();
    error InvalidAddress();
    error InvalidHash();
    error AlreadyRegistered();
    error CertificateNotFound();
    error AlreadyRevoked();
    error NotAllowedToRevoke();
    error CannotChangeOwnerRole();
    error RoleUnchanged();

    event IssuerUpdated(address indexed issuer, bool authorized);
    event CertificateIssued(bytes32 indexed documentHash, address indexed issuer, uint256 issuedAt);
    event CertificateRevoked(bytes32 indexed documentHash, address indexed revokedBy, uint256 revokedAt);

    constructor() {
        owner = msg.sender;
        issuers[msg.sender] = true;
        emit IssuerUpdated(msg.sender, true);
    }

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    modifier onlyIssuer() {
        if (!issuers[msg.sender]) revert NotAuthorizedIssuer();
        _;
    }

    /// @notice Owner memberikan atau mencabut hak penerbit.
    function setIssuer(address account, bool authorized) external onlyOwner {
        if (account == address(0)) revert InvalidAddress();
        if (account == owner) revert CannotChangeOwnerRole();
        if (issuers[account] == authorized) revert RoleUnchanged();
        issuers[account] = authorized;
        emit IssuerUpdated(account, authorized);
    }

    /// @notice Daftarkan hash SHA-256 dokumen (0x + 64 digit heksadesimal).
    function issue(bytes32 documentHash) external onlyIssuer {
        if (documentHash == bytes32(0)) revert InvalidHash();
        if (certificates[documentHash].issuer != address(0)) revert AlreadyRegistered();

        certificates[documentHash] = Certificate({
            issuer: msg.sender,
            issuedAt: block.timestamp,
            revokedAt: 0,
            revoked: false
        });
        totalIssued++;
        emit CertificateIssued(documentHash, msg.sender, block.timestamp);
    }

    /// @notice Cabut sertifikat oleh owner atau penerbit asli yang masih berwenang.
    /// @dev Soft delete: riwayat tidak dihapus dan hash tidak dapat didaftarkan ulang.
    function revoke(bytes32 documentHash) external {
        if (documentHash == bytes32(0)) revert InvalidHash();
        Certificate storage cert = certificates[documentHash];
        if (cert.issuer == address(0)) revert CertificateNotFound();
        if (msg.sender != owner && (msg.sender != cert.issuer || !issuers[msg.sender])) {
            revert NotAllowedToRevoke();
        }
        if (cert.revoked) revert AlreadyRevoked();

        cert.revoked = true;
        cert.revokedAt = block.timestamp;
        totalRevoked++;
        emit CertificateRevoked(documentHash, msg.sender, block.timestamp);
    }

    /// @notice Siapa pun boleh membaca status dan informasi penerbitan tanpa transaksi.
    /// @return status 0 = TIDAK TERDAFTAR, 1 = VALID, 2 = DICABUT.
    /// @return issuer Alamat penerbit asli.
    /// @return issuedAt Waktu penerbitan (Unix timestamp).
    /// @return revokedAt Waktu pencabutan (0 jika belum dicabut).
    function verifyByHash(bytes32 documentHash) public view returns (
        Status status, address issuer, uint256 issuedAt, uint256 revokedAt
    ) {
        Certificate storage cert = certificates[documentHash];
        if (cert.issuer == address(0)) {
            return (Status.NotRegistered, address(0), 0, 0);
        }
        return (cert.revoked ? Status.Revoked : Status.Valid,
            cert.issuer, cert.issuedAt, cert.revokedAt);
    }

    /// @notice Mengembalikan status dalam bahasa Indonesia untuk antarmuka pengguna.
    function verifyStatus(bytes32 documentHash) external view returns (string memory) {
        (Status status,,,) = verifyByHash(documentHash);
        if (status == Status.Valid) return "VALID";
        if (status == Status.Revoked) return "DICABUT";
        return "TIDAK TERDAFTAR";
    }

    /// @notice Rekap penerbitan dan pencabutan sertifikat.
    function totalValid() external view returns (uint256) {
        return totalIssued - totalRevoked;
    }
}

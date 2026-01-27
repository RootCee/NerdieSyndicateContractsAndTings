Address=0x4d410D24fAcd00EB9470d4261db855b57c9CDc0e

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Strings.sol";
import "@openzeppelin/contracts/interfaces/IERC2981.sol"; // For royalty support
import "@openzeppelin/contracts/utils/introspection/ERC165.sol"; // For ERC165 support

contract NerdieSyndicate is ERC721, Ownable, ReentrancyGuard, IERC2981 {
    using Strings for uint256;

    uint256 public constant PRICE = 0.01 ether; // Price per NFT
    uint256 public constant MAX_SUPPLY = 200; // Maximum supply of NFTs
    uint256 public totalSupply; // Current total supply
    uint256 private _nextTokenId = 0; // Start minting from token ID 0

    string public baseURI; // Base URI for IPFS metadata
    string public contractURI; // Contract-level metadata

    bool public baseURILocked; // Lock for base URI

    address public royaltyRecipient; // Address to receive royalties
    uint256 public royaltyBps; // Royalty percentage in basis points (e.g., 500 = 5%)

    constructor(
        string memory _baseURI,
        string memory _contractURI,
        address _royaltyRecipient,
        uint256 _royaltyBps
    ) ERC721("Nerdie Syndicate", "NERDIE") Ownable(msg.sender) {
        baseURI = _baseURI;
        contractURI = _contractURI;
        royaltyRecipient = _royaltyRecipient;
        royaltyBps = _royaltyBps;
    }

    // ========== Minting Functions ==========

    // Mint a specified quantity of NFTs (paid)
    function mint(address to, uint256 quantity) external payable nonReentrant {
        require(totalSupply + quantity <= MAX_SUPPLY, "Exceeds max supply");
        require(msg.value == PRICE * quantity, "Incorrect ETH amount");

        for (uint256 i = 0; i < quantity; i++) {
            _safeMint(to, _nextTokenId);
            _nextTokenId++;
            totalSupply++;
        }
    }

    // Owner can mint a specified quantity of NFTs for free
    function ownerMint(address to, uint256 quantity) external onlyOwner {
        require(totalSupply + quantity <= MAX_SUPPLY, "Exceeds max supply");

        for (uint256 i = 0; i < quantity; i++) {
            _safeMint(to, _nextTokenId);
            _nextTokenId++;
            totalSupply++;
        }
    }

    // ========== Metadata Management ==========

    // Set the base URI for IPFS metadata
    function setBaseURI(string memory _baseURI) external onlyOwner {
        require(!baseURILocked, "Base URI is locked");
        baseURI = _baseURI;
    }

    // Lock the base URI permanently
    function lockBaseURI() external onlyOwner {
        baseURILocked = true;
    }

    // Set the contract URI
    function setContractURI(string memory _contractURI) external onlyOwner {
        contractURI = _contractURI;
    }

    // Override tokenURI to return IPFS metadata URL
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        require(_tokenExists(tokenId), "Token does not exist");
        return string(abi.encodePacked(baseURI, tokenId.toString(), ".json"));
    }

    // Check if a token exists
    function _tokenExists(uint256 tokenId) internal view returns (bool) {
        try this.ownerOf(tokenId) {
            return true; // Token exists
        } catch {
            return false; // Token does not exist
        }
    }

    // ========== Royalty Functionality ==========

    // Set royalty recipient and percentage
    function setRoyaltyInfo(address _royaltyRecipient, uint256 _royaltyBps) external onlyOwner {
        require(_royaltyRecipient != address(0), "Royalty recipient cannot be zero address");
        require(_royaltyBps <= 10_000, "Royalty percentage cannot exceed 100%");
        royaltyRecipient = _royaltyRecipient;
        royaltyBps = _royaltyBps;
    }

    // EIP-2981: Royalty info for a token
    function royaltyInfo(uint256 /* tokenId */, uint256 salePrice)
        external
        view
        override
        returns (address receiver, uint256 royaltyAmount)
    {
        receiver = royaltyRecipient;
        royaltyAmount = (salePrice * royaltyBps) / 10_000; // Calculate royalty amount
    }

    // ========== ERC165 Support ==========

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC721, IERC165)
        returns (bool)
    {
        return interfaceId == type(IERC2981).interfaceId || super.supportsInterface(interfaceId);
    }

    // ========== Withdraw Funds ==========

    function withdraw() external onlyOwner nonReentrant {
        payable(owner()).transfer(address(this).balance);
    }
}
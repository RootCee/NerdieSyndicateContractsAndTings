Address: 0xfB69859976925EC6BD885E8e71c51591C6dBbb5c

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract NerdieBlaqSyndicateBusinesses is ERC1155, Ownable {
    // Mapping for maximum supply per business type (tokenId)
    mapping(uint256 => uint256) public maxSupply;
    // Mapping to track how many tokens of each type have been minted
    mapping(uint256 => uint256) public totalMinted;
    // Mapping for price per business type (in wei)
    mapping(uint256 => uint256) public businessPrice;
    // Mapping for business names per tokenId
    mapping(uint256 => string) public businessName;

    // Address for the liquidity manager contract (optional)
    address public liquidityManager;
    // Percentage of mint fee to send for liquidity (e.g., 20 means 20%)
    uint8 public liquidityPercentage;

    event BusinessMinted(address indexed buyer, uint256 indexed tokenId, uint256 amount);
    event URIUpdated(string newURI);

    // Precomputed selector for the addLiquidity() function
    bytes4 private constant ADD_LIQUIDITY_SELECTOR = bytes4(keccak256("addLiquidity()"));

    constructor(string memory uri) ERC1155(uri) Ownable(msg.sender) {
        // Set maximum supply for each business type (token IDs 1 to 5)
        maxSupply[1] = 100; // Retail Business
        maxSupply[2] = 50;  // Tech Startup
        maxSupply[3] = 75;  // Entertainment Venue
        maxSupply[4] = 60;  // Manufacturing Unit
        maxSupply[5] = 40;  // Financial Institution

        // Set business names for each token id
        businessName[1] = "Retail Business";
        businessName[2] = "Tech Startup";
        businessName[3] = "Entertainment Venue";
        businessName[4] = "Manufacturing Unit";
        businessName[5] = "Financial Institution";

        // Set the prices for each business type (in wei)
        businessPrice[1] = 0.01 ether;
        businessPrice[2] = 0.015 ether;
        businessPrice[3] = 0.012 ether;
        businessPrice[4] = 0.02 ether;
        businessPrice[5] = 0.025 ether;

        // Default liquidity percentage (20% of each mint fee)
        liquidityPercentage = 20;
    }

    // Modifier to ensure only valid business types (token IDs 1 to 5) are used.
    modifier validTokenId(uint256 tokenId) {
        require(tokenId >= 1 && tokenId <= 5, "Invalid business type");
        _;
    }

    // Update the base token URI. This function can be called by the owner to update the metadata URI.
    function updateURI(string memory newURI) external onlyOwner {
        _setURI(newURI);
        emit URIUpdated(newURI);
    }

    // Owner can set or update the liquidity manager contract address.
    function setLiquidityManager(address _liquidityManager) external onlyOwner {
        require(_liquidityManager != address(0), "Invalid address");
        liquidityManager = _liquidityManager;
    }

    // Owner can update the liquidity percentage.
    function setLiquidityPercentage(uint8 _liquidityPercentage) external onlyOwner {
        require(_liquidityPercentage <= 100, "Percentage must be <= 100");
        liquidityPercentage = _liquidityPercentage;
    }

    // Owner can update business parameters including max supply, price, and name.
    function setBusinessParameters(
        uint256 tokenId,
        uint256 _maxSupply,
        uint256 _price,
        string memory _name
    ) external onlyOwner validTokenId(tokenId) {
        maxSupply[tokenId] = _maxSupply;
        businessPrice[tokenId] = _price;
        businessName[tokenId] = _name;
    }

    // Mint a business NFT of a specific type.
    // A portion of the minting fee is forwarded to the liquidity manager.
    function mintBusiness(uint256 tokenId, uint256 amount) external payable validTokenId(tokenId) {
        // Load variables into memory to save gas on storage reads.
        uint256 price = businessPrice[tokenId];
        uint256 supply = maxSupply[tokenId];
        uint256 minted = totalMinted[tokenId];
        uint256 totalCost = price * amount;

        require(minted + amount <= supply, "Exceeds max supply");
        require(msg.value >= totalCost, "Insufficient ETH sent");

        // Use unchecked block since overflow is not a concern here.
        unchecked {
            totalMinted[tokenId] = minted + amount;
        }
        _mint(msg.sender, tokenId, amount, "");
        emit BusinessMinted(msg.sender, tokenId, amount);

        // Forward a portion of the mint fee for liquidity if liquidityManager is set.
        if (liquidityManager != address(0) && liquidityPercentage > 0) {
            uint256 liquidityAmount = (msg.value * liquidityPercentage) / 100;
            (bool success, ) = liquidityManager.call{value: liquidityAmount}(
                abi.encodeWithSelector(ADD_LIQUIDITY_SELECTOR)
            );
            require(success, "Liquidity addition failed");
        }
    }

    // Withdraw remaining funds from the contract to the owner's address.
    function withdraw() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }
}

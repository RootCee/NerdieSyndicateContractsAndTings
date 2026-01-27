Address: 0x83B4f3450F517FecBAF93c10Dad3DbECfAceD2a4

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC1155/IERC1155.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
// Import ERC1155Receiver from OpenZeppelin
import "@openzeppelin/contracts/token/ERC1155/utils/ERC1155Receiver.sol";

interface IBurnableToken is IERC20 {
    function burn(uint256 amount) external;
}

contract BusinessStakingWithBurn is Ownable, ERC1155Receiver {
    IERC1155 public businessNFT;
    IBurnableToken public nerdieToken; // Reward token (must support burn)

    // Structure to track each user's staking data for a given business type (tokenId)
    struct Stake {
        uint256 amount;          // Number of NFTs staked
        uint256 lastUpdateTime;  // Last timestamp when rewards were calculated
        uint256 pendingReward;   // Accumulated rewards not yet claimed
    }

    // Mapping: user address => tokenId => Stake
    mapping(address => mapping(uint256 => Stake)) public stakes;

    // Reward rate per second per NFT for each business type (tokenId)
    mapping(uint256 => uint256) public rewardRate;

    // Burn percentage on rewards when claiming (e.g., 10 means 10%)
    uint256 public burnPercentage;

    event Staked(address indexed user, uint256 indexed tokenId, uint256 amount);
    event Unstaked(address indexed user, uint256 indexed tokenId, uint256 amount);
    event RewardClaimed(address indexed user, uint256 indexed tokenId, uint256 netReward, uint256 burned);

    constructor(IERC1155 _businessNFT, IBurnableToken _nerdieToken) Ownable(msg.sender) {
        businessNFT = _businessNFT;
        nerdieToken = _nerdieToken;
        burnPercentage = 10; // Default: burn 10% of the reward when claimed
    }

    // Admin function: Set reward rate (tokens per second per NFT) for a specific business type (tokenId)
    function setRewardRate(uint256 tokenId, uint256 _rewardRate) external onlyOwner {
        rewardRate[tokenId] = _rewardRate;
    }

    // Admin function: Set the burn percentage on rewards
    function setBurnPercentage(uint256 _burnPercentage) external onlyOwner {
        require(_burnPercentage <= 100, "Burn percentage cannot exceed 100");
        burnPercentage = _burnPercentage;
    }

    // Stake business NFT tokens (caller must first own or be approved for the tokens)
    function stake(uint256 tokenId, uint256 amount) external {
        // Update any accrued rewards before modifying the stake
        _updateReward(msg.sender, tokenId);
        businessNFT.safeTransferFrom(msg.sender, address(this), tokenId, amount, "");
        stakes[msg.sender][tokenId].amount += amount;
        stakes[msg.sender][tokenId].lastUpdateTime = block.timestamp;
        emit Staked(msg.sender, tokenId, amount);
    }

    // Unstake business NFT tokens
    function unstake(uint256 tokenId, uint256 amount) external {
        Stake storage st = stakes[msg.sender][tokenId];
        require(st.amount >= amount, "Not enough staked");
        _updateReward(msg.sender, tokenId);
        st.amount -= amount;
        businessNFT.safeTransferFrom(address(this), msg.sender, tokenId, amount, "");
        st.lastUpdateTime = block.timestamp;
        emit Unstaked(msg.sender, tokenId, amount);
    }

    // Claim accumulated rewards for a specific business type (tokenId)
    function claimReward(uint256 tokenId) external {
        _updateReward(msg.sender, tokenId);
        Stake storage st = stakes[msg.sender][tokenId];
        uint256 reward = st.pendingReward;
        require(reward > 0, "No rewards available");
        st.pendingReward = 0;

        // Calculate the portion to burn and the net reward to transfer
        uint256 burnAmount = (reward * burnPercentage) / 100;
        uint256 netReward = reward - burnAmount;

        // Burn the designated amount from the staking contract's reward pool
        nerdieToken.burn(burnAmount);
        // Transfer the net reward tokens to the user
        require(nerdieToken.transfer(msg.sender, netReward), "Reward transfer failed");

        emit RewardClaimed(msg.sender, tokenId, netReward, burnAmount);
    }

    // Internal function to update a user's accrued reward for a given business type (tokenId)
    function _updateReward(address user, uint256 tokenId) internal {
        Stake storage st = stakes[user][tokenId];
        if (st.amount > 0) {
            uint256 timeDiff = block.timestamp - st.lastUpdateTime;
            uint256 additionalReward = timeDiff * rewardRate[tokenId] * st.amount;
            st.pendingReward += additionalReward;
            st.lastUpdateTime = block.timestamp;
        } else {
            st.lastUpdateTime = block.timestamp;
        }
    }

    // --- ERC1155Receiver Implementation ---
    function onERC1155Received(
        address operator,
        address from,
        uint256 id,
        uint256 value,
        bytes calldata data
    ) external pure override returns (bytes4) {
        return this.onERC1155Received.selector;
    }

    function onERC1155BatchReceived(
        address operator,
        address from,
        uint256[] calldata ids,
        uint256[] calldata values,
        bytes calldata data
    ) external pure override returns (bytes4) {
        return this.onERC1155BatchReceived.selector;
    }

    // Override supportsInterface to include ERC1155Receiver interface support.
    function supportsInterface(bytes4 interfaceId) public view virtual override returns (bool) {
        return interfaceId == type(IERC1155Receiver).interfaceId || super.supportsInterface(interfaceId);
    }
}

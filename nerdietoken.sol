Address:0x4B138Bd7e18a3A725a4672814F84B00711c1939D

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract NerdieToken is ERC20, Ownable {
    uint256 public constant MAX_SUPPLY = 100_000_000 * 10 ** 18; // 100 million tokens
    // Burn fee percentage on each transfer (e.g., 1 means 1%)
    uint256 public burnFeePercentage;

    constructor() ERC20("Nerdie Token", "NERDIE") Ownable(msg.sender) {
        // Initial minting to the deployer/treasury (e.g., 10 million tokens)
        _mint(msg.sender, 10_000_000 * 10 ** 18);
        // Set an initial burn fee (for example, 1% burn on every transfer)
        burnFeePercentage = 1;
    }

    // Owner can update the burn fee percentage (ensure it doesn't exceed a reasonable limit)
    function setBurnFeePercentage(uint256 _burnFeePercentage) external onlyOwner {
        require(_burnFeePercentage <= 10, "Burn fee too high");
        burnFeePercentage = _burnFeePercentage;
    }

    // Owner mint function for rewards, ensuring total supply never exceeds MAX_SUPPLY.
    function mint(address to, uint256 amount) external onlyOwner {
        require(totalSupply() + amount <= MAX_SUPPLY, "Exceeds max supply");
        _mint(to, amount);
    }

    // Override transfer to implement fee deduction.
    function transfer(address recipient, uint256 amount) public virtual override returns (bool) {
        uint256 fee = (amount * burnFeePercentage) / 100;
        uint256 sendAmount = amount - fee;
        // Call the parent transfer function for the net amount.
        bool success = super.transfer(recipient, sendAmount);
        if (fee > 0) {
            // Burn the fee from the sender's balance.
            _burn(_msgSender(), fee);
        }
        return success;
    }

    // Override transferFrom to implement fee deduction.
    function transferFrom(address sender, address recipient, uint256 amount) public virtual override returns (bool) {
        uint256 fee = (amount * burnFeePercentage) / 100;
        uint256 sendAmount = amount - fee;
        // Call the parent transferFrom function for the net amount.
        bool success = super.transferFrom(sender, recipient, sendAmount);
        if (fee > 0) {
            // Burn the fee from the sender's balance.
            _burn(sender, fee);
        }
        return success;
    }

    // Allow token holders to manually burn their tokens.
    function burn(uint256 amount) external {
        _burn(_msgSender(), amount);
    }
}

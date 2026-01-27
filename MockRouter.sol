Address:0x70A37D527f8661fBA02068C222625EC700462F32

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";

contract MockRouter is Ownable {
    event LiquidityAdded(uint256 ethAmount);
    event TokensSwapped(uint256 ethAmount, uint256 tokenAmount);

    constructor() Ownable(msg.sender) {
        // Optional initialization code
    }

    // Returns a dummy WETH address (for testing)
    function WETH() external pure returns (address) {
        return address(0);
    }

    /**
     * @notice Simulates swapping ETH for tokens.
     * @dev For testing, it returns an array where the first element is msg.value and the last is msg.value * 2.
     */
    function swapExactETHForTokens(
        uint amountOutMin,
        address[] calldata path,
        address to,
        uint deadline
    ) external payable returns (uint[] memory amounts) {
        // Ignore amountOutMin, path, and deadline for testing purposes.
        amounts = new uint[](path.length);
        amounts[0] = msg.value;
        // Simulate receiving twice the ETH amount in tokens.
        amounts[amounts.length - 1] = msg.value * 2;
        emit TokensSwapped(msg.value, amounts[amounts.length - 1]);
        return amounts;
    }

    /**
     * @notice Simulates adding liquidity to an ETH/token pair.
     * @dev For testing, it returns the provided token amount, ETH amount, and a dummy liquidity value.
     */
    function addLiquidityETH(
        address token,
        uint amountTokenDesired,
        uint amountTokenMin,
        uint amountETHMin,
        address to,
        uint deadline
    ) external payable returns (uint amountToken, uint amountETH, uint liquidity) {
        // For testing, simply assume the desired token amount and the received ETH are added as liquidity.
        amountToken = amountTokenDesired;
        amountETH = msg.value;
        liquidity = amountTokenDesired + msg.value;
        emit LiquidityAdded(msg.value);
        return (amountToken, amountETH, liquidity);
    }
}

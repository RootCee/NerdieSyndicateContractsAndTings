Address: 0xbA152bc3dbF3418A12EeA7f2Bc578708d17f0e70

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@uniswap/v2-periphery/contracts/interfaces/IUniswapV2Router02.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract LiquidityManager is Ownable {
    IUniswapV2Router02 public router;
    IERC20 public nerdieToken;
    // The address that will receive the liquidity pool tokens
    address public liquidityReceiver;

    event Swapped(uint256 ethSwapped, uint256 tokensReceived);
    event LiquidityAdded(uint256 tokenAmount, uint256 ethAmount, uint256 liquidity);

    constructor(
        IUniswapV2Router02 _router,
        IERC20 _nerdieToken,
        address _liquidityReceiver
    ) Ownable(msg.sender) {
        require(_liquidityReceiver != address(0), "Invalid liquidity receiver");
        router = _router;
        nerdieToken = _nerdieToken;
        liquidityReceiver = _liquidityReceiver;
    }

    // Internal helper: returns the swap path [WETH, NerdieToken]
    function getPathForETHToToken() internal view returns (address[] memory) {
        address[] memory path = new address[](2);
        path[0] = router.WETH();
        path[1] = address(nerdieToken);
        return path;
    }

    /**
     * @notice Adds liquidity to the Nerdie/ETH pool using provided parameters.
     * @param amountOutMin Minimum amount of Nerdie tokens expected from the swap.
     * @param tokenAmountMin Minimum amount of Nerdie tokens to add as liquidity.
     * @param ethAmountMin Minimum amount of ETH to add as liquidity.
     * @param deadline Unix timestamp after which the transaction will revert.
     */
    function addLiquidityWithParams(
        uint256 amountOutMin,
        uint256 tokenAmountMin,
        uint256 ethAmountMin,
        uint256 deadline
    ) public payable {
        require(msg.value > 0, "No ETH sent");

        // Calculate halves of the incoming ETH.
        uint256 half = msg.value / 2;
        uint256 otherHalf = msg.value - half;

        {
            // Use an inner block to limit the scope of local variables.
            uint256[] memory swapAmounts = router.swapExactETHForTokens{value: half}(
                amountOutMin,
                getPathForETHToToken(),
                address(this),
                deadline
            );
            uint256 tokenAmount = swapAmounts[swapAmounts.length - 1];
            emit Swapped(half, tokenAmount);

            nerdieToken.approve(address(router), tokenAmount);

            (uint256 amountToken, uint256 amountETH, uint256 liquidity) = router.addLiquidityETH{value: otherHalf}(
                address(nerdieToken),
                tokenAmount,
                tokenAmountMin,
                ethAmountMin,
                liquidityReceiver,
                deadline
            );
            emit LiquidityAdded(amountToken, amountETH, liquidity);
        }
    }

    /**
     * @notice Parameterless addLiquidity function for testing.
     * Uses default slippage values and a deadline 5 minutes from now.
     * This function calls addLiquidityWithParams externally to allow value forwarding.
     */
    function addLiquidity() external payable {
        uint256 defaultAmountOutMin = 1;
        uint256 defaultTokenAmountMin = 1;
        uint256 defaultEthAmountMin = 1;
        uint256 defaultDeadline = block.timestamp + 300; // 5 minutes from now
        // Use an external call via "this." to set call options like {value: msg.value}
        this.addLiquidityWithParams{value: msg.value}(
            defaultAmountOutMin,
            defaultTokenAmountMin,
            defaultEthAmountMin,
            defaultDeadline
        );
    }
}

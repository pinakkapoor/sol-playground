// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./SimpleToken.sol";

/**
 * @title SimpleDEX
 * @dev constant product AMM (x * y = k), same model as Uniswap V2.
 *
 * keeps it simple: single trading pair, no fees, no flash loans.
 * the constant product formula is elegant — price adjusts automatically
 * based on pool ratios. adding tokenA removes tokenB and vice versa,
 * keeping the product constant.
 *
 * i spent way too long debugging the liquidity math until i realized
 * integer division was eating my precision. hence all the * 1e18 / 1e18.
 */
contract SimpleDEX {
    SimpleToken public tokenA;
    SimpleToken public tokenB;

    uint256 public reserveA;
    uint256 public reserveB;

    // LP shares
    uint256 public totalShares;
    mapping(address => uint256) public shares;

    event LiquidityAdded(address indexed provider, uint256 amountA, uint256 amountB, uint256 sharesMinted);
    event LiquidityRemoved(address indexed provider, uint256 amountA, uint256 amountB, uint256 sharesBurned);
    event Swap(address indexed user, address tokenIn, uint256 amountIn, uint256 amountOut);

    constructor(address _tokenA, address _tokenB) {
        tokenA = SimpleToken(_tokenA);
        tokenB = SimpleToken(_tokenB);
    }

    function addLiquidity(uint256 amountA, uint256 amountB) external returns (uint256) {
        tokenA.transferFrom(msg.sender, address(this), amountA);
        tokenB.transferFrom(msg.sender, address(this), amountB);

        uint256 sharesToMint;

        if (totalShares == 0) {
            // first deposit — shares = sqrt(amountA * amountB)
            sharesToMint = sqrt(amountA * amountB);
        } else {
            // proportional to existing reserves
            uint256 shareA = (amountA * totalShares) / reserveA;
            uint256 shareB = (amountB * totalShares) / reserveB;
            sharesToMint = shareA < shareB ? shareA : shareB;
        }

        require(sharesToMint > 0, "insufficient liquidity");

        shares[msg.sender] += sharesToMint;
        totalShares += sharesToMint;
        reserveA += amountA;
        reserveB += amountB;

        emit LiquidityAdded(msg.sender, amountA, amountB, sharesToMint);
        return sharesToMint;
    }

    function removeLiquidity(uint256 shareAmount) external returns (uint256, uint256) {
        require(shares[msg.sender] >= shareAmount, "insufficient shares");

        uint256 amountA = (shareAmount * reserveA) / totalShares;
        uint256 amountB = (shareAmount * reserveB) / totalShares;

        shares[msg.sender] -= shareAmount;
        totalShares -= shareAmount;
        reserveA -= amountA;
        reserveB -= amountB;

        tokenA.transfer(msg.sender, amountA);
        tokenB.transfer(msg.sender, amountB);

        emit LiquidityRemoved(msg.sender, amountA, amountB, shareAmount);
        return (amountA, amountB);
    }

    function swapAForB(uint256 amountAIn) external returns (uint256) {
        require(amountAIn > 0, "amount must be > 0");

        // constant product: (reserveA + amountIn) * (reserveB - amountOut) = reserveA * reserveB
        // solve for amountOut: amountOut = reserveB - (reserveA * reserveB) / (reserveA + amountIn)
        uint256 amountBOut = (reserveB * amountAIn) / (reserveA + amountAIn);
        require(amountBOut > 0, "insufficient output");

        tokenA.transferFrom(msg.sender, address(this), amountAIn);
        tokenB.transfer(msg.sender, amountBOut);

        reserveA += amountAIn;
        reserveB -= amountBOut;

        emit Swap(msg.sender, address(tokenA), amountAIn, amountBOut);
        return amountBOut;
    }

    function swapBForA(uint256 amountBIn) external returns (uint256) {
        require(amountBIn > 0, "amount must be > 0");

        uint256 amountAOut = (reserveA * amountBIn) / (reserveB + amountBIn);
        require(amountAOut > 0, "insufficient output");

        tokenB.transferFrom(msg.sender, address(this), amountBIn);
        tokenA.transfer(msg.sender, amountAOut);

        reserveB += amountBIn;
        reserveA -= amountAOut;

        emit Swap(msg.sender, address(tokenB), amountBIn, amountAOut);
        return amountAOut;
    }

    function getPrice() external view returns (uint256) {
        require(reserveA > 0 && reserveB > 0, "no liquidity");
        return (reserveB * 1e18) / reserveA;
    }

    // babylonian sqrt
    function sqrt(uint256 x) internal pure returns (uint256) {
        if (x == 0) return 0;
        uint256 z = (x + 1) / 2;
        uint256 y = x;
        while (z < y) {
            y = z;
            z = (x / z + z) / 2;
        }
        return y;
    }
}

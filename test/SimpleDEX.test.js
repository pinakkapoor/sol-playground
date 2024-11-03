const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SimpleDEX", function () {
  let tokenA, tokenB, dex;
  let owner, alice;

  const INITIAL_SUPPLY = 1000000; // will be * 10^18

  beforeEach(async function () {
    [owner, alice] = await ethers.getSigners();

    const Token = await ethers.getContractFactory("SimpleToken");
    tokenA = await Token.deploy("TokenA", "TKA", INITIAL_SUPPLY);
    tokenB = await Token.deploy("TokenB", "TKB", INITIAL_SUPPLY);

    const DEX = await ethers.getContractFactory("SimpleDEX");
    dex = await DEX.deploy(await tokenA.getAddress(), await tokenB.getAddress());
  });

  it("should add initial liquidity", async function () {
    const amountA = ethers.parseEther("1000");
    const amountB = ethers.parseEther("2000");

    await tokenA.approve(await dex.getAddress(), amountA);
    await tokenB.approve(await dex.getAddress(), amountB);

    await dex.addLiquidity(amountA, amountB);

    expect(await dex.reserveA()).to.equal(amountA);
    expect(await dex.reserveB()).to.equal(amountB);
    expect(await dex.totalShares()).to.be.gt(0);
  });

  it("should swap A for B", async function () {
    // setup liquidity
    const liqA = ethers.parseEther("10000");
    const liqB = ethers.parseEther("10000");
    await tokenA.approve(await dex.getAddress(), liqA);
    await tokenB.approve(await dex.getAddress(), liqB);
    await dex.addLiquidity(liqA, liqB);

    // swap
    const swapAmount = ethers.parseEther("100");
    await tokenA.approve(await dex.getAddress(), swapAmount);

    const balBefore = await tokenB.balanceOf(owner.address);
    await dex.swapAForB(swapAmount);
    const balAfter = await tokenB.balanceOf(owner.address);

    // should receive slightly less than 100 due to price impact
    const received = balAfter - balBefore;
    expect(received).to.be.gt(0);
    expect(received).to.be.lt(swapAmount); // price impact
  });

  it("should maintain constant product after swap", async function () {
    const liqA = ethers.parseEther("10000");
    const liqB = ethers.parseEther("10000");
    await tokenA.approve(await dex.getAddress(), liqA);
    await tokenB.approve(await dex.getAddress(), liqB);
    await dex.addLiquidity(liqA, liqB);

    const kBefore = (await dex.reserveA()) * (await dex.reserveB());

    const swapAmount = ethers.parseEther("500");
    await tokenA.approve(await dex.getAddress(), swapAmount);
    await dex.swapAForB(swapAmount);

    const kAfter = (await dex.reserveA()) * (await dex.reserveB());

    // k should stay the same (or increase slightly due to rounding)
    expect(kAfter).to.be.gte(kBefore);
  });
});

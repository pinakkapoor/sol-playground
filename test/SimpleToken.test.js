const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("SimpleToken", function () {
  let token;
  let owner, alice, bob;

  beforeEach(async function () {
    [owner, alice, bob] = await ethers.getSigners();
    const Token = await ethers.getContractFactory("SimpleToken");
    token = await Token.deploy("TestToken", "TT", 1000000);
  });

  it("should assign total supply to deployer", async function () {
    const balance = await token.balanceOf(owner.address);
    expect(balance).to.equal(await token.totalSupply());
  });

  it("should transfer tokens", async function () {
    const amount = ethers.parseEther("100");
    await token.transfer(alice.address, amount);

    expect(await token.balanceOf(alice.address)).to.equal(amount);
  });

  it("should fail on insufficient balance", async function () {
    const amount = ethers.parseEther("100");
    await expect(
      token.connect(alice).transfer(bob.address, amount)
    ).to.be.revertedWith("insufficient balance");
  });

  it("should handle approve and transferFrom", async function () {
    const amount = ethers.parseEther("50");

    await token.approve(alice.address, amount);
    expect(await token.allowance(owner.address, alice.address)).to.equal(amount);

    await token.connect(alice).transferFrom(owner.address, bob.address, amount);
    expect(await token.balanceOf(bob.address)).to.equal(amount);
  });

  it("should fail transferFrom without allowance", async function () {
    const amount = ethers.parseEther("50");
    await expect(
      token.connect(alice).transferFrom(owner.address, bob.address, amount)
    ).to.be.revertedWith("insufficient allowance");
  });
});

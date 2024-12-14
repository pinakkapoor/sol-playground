const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("MultiSig", function () {
  let multisig;
  let owner1, owner2, owner3, nonOwner;

  beforeEach(async function () {
    [owner1, owner2, owner3, nonOwner] = await ethers.getSigners();

    const MultiSig = await ethers.getContractFactory("MultiSig");
    multisig = await MultiSig.deploy(
      [owner1.address, owner2.address, owner3.address],
      2 // 2-of-3
    );

    // fund the wallet
    await owner1.sendTransaction({
      to: await multisig.getAddress(),
      value: ethers.parseEther("10"),
    });
  });

  it("should submit a transaction", async function () {
    await multisig.submit(nonOwner.address, ethers.parseEther("1"), "0x");
    expect(await multisig.getTransactionCount()).to.equal(1);
  });

  it("should not allow non-owners to submit", async function () {
    await expect(
      multisig.connect(nonOwner).submit(nonOwner.address, ethers.parseEther("1"), "0x")
    ).to.be.revertedWith("not owner");
  });

  it("should execute after enough confirmations", async function () {
    await multisig.submit(nonOwner.address, ethers.parseEther("1"), "0x");

    await multisig.connect(owner1).confirm(0);
    await multisig.connect(owner2).confirm(0);

    const balBefore = await ethers.provider.getBalance(nonOwner.address);
    await multisig.execute(0);
    const balAfter = await ethers.provider.getBalance(nonOwner.address);

    expect(balAfter - balBefore).to.equal(ethers.parseEther("1"));
  });

  it("should not execute without enough confirmations", async function () {
    await multisig.submit(nonOwner.address, ethers.parseEther("1"), "0x");
    await multisig.connect(owner1).confirm(0);

    // only 1 confirmation, need 2
    await expect(multisig.execute(0)).to.be.revertedWith("not enough confirmations");
  });

  it("should allow revoking confirmation", async function () {
    await multisig.submit(nonOwner.address, ethers.parseEther("1"), "0x");
    await multisig.connect(owner1).confirm(0);
    await multisig.connect(owner1).revoke(0);

    const tx = await multisig.transactions(0);
    expect(tx.confirmations).to.equal(0);
  });
});

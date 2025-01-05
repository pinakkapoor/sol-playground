const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  console.log("deploying with:", deployer.address);

  // deploy token
  const Token = await ethers.getContractFactory("SimpleToken");
  const token = await Token.deploy("PlaygroundToken", "PLAY", 1000000);
  await token.waitForDeployment();
  console.log("SimpleToken deployed to:", await token.getAddress());

  // deploy another token for DEX
  const tokenB = await Token.deploy("QuoteToken", "QUOTE", 1000000);
  await tokenB.waitForDeployment();
  console.log("QuoteToken deployed to:", await tokenB.getAddress());

  // deploy DEX
  const DEX = await ethers.getContractFactory("SimpleDEX");
  const dex = await DEX.deploy(await token.getAddress(), await tokenB.getAddress());
  await dex.waitForDeployment();
  console.log("SimpleDEX deployed to:", await dex.getAddress());
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});

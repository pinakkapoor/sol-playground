# sol-playground

learning solidity by building the contracts that power defi. each one is tested and commented to hell because i learn by writing things down.

## contracts

### SimpleToken
ERC-20 from scratch. didn't use OpenZeppelin on purpose — wanted to understand every line of `transfer`, `approve`, `transferFrom`.

### SimpleDEX
constant product AMM (same model as Uniswap V2). single pair, no fees. the math is deceptively simple but integer division precision almost killed me.

### Staking
stake tokens, earn rewards. uses the reward-per-token accumulator pattern (Synthetix-style). this was the hardest one conceptually — took me a while to understand why you don't recalculate every staker's reward on every update.

### MultiSig
M-of-N multi-signature wallet. submit → confirm → execute. good exercise in access control patterns and state machines.

## setup

```bash
npm install
npx hardhat compile
npx hardhat test
```

## what i learned

- solidity's integer math requires thinking about precision constantly
- the approve/transferFrom pattern makes sense once you understand why direct "push" transfers to contracts are dangerous
- event logging is critical — you can't query contract state history without events
- gas optimization is a completely different way of thinking about code efficiency
- Hardhat's console.log in Solidity is a lifesaver for debugging

## next

- [ ] add fees to the DEX
- [ ] flash loan contract
- [ ] governance token with voting
- [ ] deploy to Sepolia testnet

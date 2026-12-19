# ERC20 101 (Foundry)

Complete Foundry implementation of the **ERC20 101** workshop (aligned with `Elli610/Blockchain-101` on Sepolia), including `IExerciceSolution`, `ERC20Base`, `ExerciceSolution`, `AllInOneSolution` (`ex10_allInOne`), local `ERC20TD`/`Evaluator` test harness, unit/integration/fuzz tests, and deployment scripts.

## Project Structure

- `src/interfaces/IERC20.sol` — EIP-20 token interface
- `src/interfaces/IExerciceSolution.sol` — Workshop evaluation interface (`symbol`, `getToken`, `buyToken`, `isCustomerWhiteListed`, `customerTierLevel`)
- `src/interfaces/IAllInOneSolution.sol` — Single-transaction bonus interface (`completeWorkshop`)
- `src/ERC20Base.sol` — Dependency-free EIP-20 base implementation (18 decimals, custom errors, infinite allowance support)
- `src/ExerciceSolution.sol` — Complete workshop solution covering `ex1`–`ex9`:
  - `getToken()` faucet mint (`100 * 1e18` tokens) with optional allowlist gating
  - `buyToken()` proportional ETH sale (`msg.value * 1000 * tier`) with optional allowlist + multi-tier gating (Tier 2 mints `2x` Tier 1)
  - Owner-only controls: `setAllowlist`, `setCustomerTier`, `setAllowlistEnabled`, `setTierEnabled`, `withdraw`
- `src/AllInOneSolution.sol` — Completes `ex1`–`ex9` atomically inside `completeWorkshop()` via `ex10_allInOne()` for **22/22 TD points**
- `test/mocks/ERC20TD.sol` & `test/mocks/Evaluator.sol` — Local test copies of `l-henri/erc20-101` contracts
- `test/ExerciceSolution.t.sol` — Full `ex1`–`ex10` Evaluator flow, ERC-20 unit tests, access control tests, and fuzz tests
- `script/DeployERC20101.s.sol` — Foundry deployment scripts for `ExerciceSolution` and `AllInOneSolution`

## Build & Test

```shell
forge build
forge test -vv
```

## Deploy

### Deploy `ExerciceSolution`

```shell
TOKEN_NAME="MyToken" TOKEN_SYMBOL="MTK" INITIAL_SUPPLY=1000000000000000000000000 \
  forge script script/DeployERC20101.s.sol:DeployERC20101 \
  --rpc-url <rpc_url> --private-key <private_key> --broadcast
```

### Deploy `AllInOneSolution`

```shell
EVALUATOR_ADDRESS=0x05A644d6d9BBd85861ff927245aaC13bd56e6d57 \
  forge script script/DeployERC20101.s.sol:DeployAllInOne \
  --rpc-url <rpc_url> --private-key <private_key> --broadcast
```

## Official Sepolia TD Addresses (`Elli610/Blockchain-101`)

- `ERC20_101`: `0xe9b502e84D3E0A6deDB58aa61612DcB543D5eB42`
- `Evaluator`: `0x05A644d6d9BBd85861ff927245aaC13bd56e6d57`

> Note: `Elli610`'s `Evaluator` also includes `ex0_setupProject()` (call once before `ex1`–`ex9` when collecting points manually on Sepolia).

<details>
<summary>Legacy <code>l-henri/erc20-101</code> Sepolia addresses</summary>

- `ERC20TD`: `0x114452017Cdd009005C3b7eda7F0ef68aE2012bf`
- `Evaluator`: `0x871676618E2B0db54eeD3c1398d044304B94E168`
</details>

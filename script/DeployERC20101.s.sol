// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {ExerciceSolution} from "../src/ExerciceSolution.sol";
import {AllInOneSolution} from "../src/AllInOneSolution.sol";

/// @notice Deploys `ExerciceSolution` using env vars (with sensible local defaults).
contract DeployERC20101 is Script {
    function run() external returns (ExerciceSolution solution) {
        string memory name = vm.envOr("TOKEN_NAME", string("ERC20-101 Token"));
        string memory symbol = vm.envOr("TOKEN_SYMBOL", string("E101"));
        uint256 initialSupply = vm.envOr("INITIAL_SUPPLY", uint256(1_000_000 * 1e18));

        vm.startBroadcast();
        solution = new ExerciceSolution(name, symbol, initialSupply);
        vm.stopBroadcast();
    }
}

/// @notice Deploys `AllInOneSolution` targeting the configured `Evaluator` address.
contract DeployAllInOne is Script {
    function run() external returns (AllInOneSolution allInOne) {
        address evaluator = vm.envAddress("EVALUATOR_ADDRESS");

        vm.startBroadcast();
        allInOne = new AllInOneSolution(evaluator);
        vm.stopBroadcast();
    }
}

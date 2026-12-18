// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IAllInOneSolution} from "./interfaces/IAllInOneSolution.sol";
import {IExerciceSolution} from "./interfaces/IExerciceSolution.sol";
import {ExerciceSolution} from "./ExerciceSolution.sol";

interface IEvaluator {
    function ex1_getTickerAndSupply() external;
    function submitExercice(IExerciceSolution studentExercice) external;
    function readTicker(address studentAddress) external view returns (string memory);
    function readSupply(address studentAddress) external view returns (uint256);
    function ex2_testErc20TickerAndSupply() external;
    function ex3_testGetToken() external;
    function ex4_testBuyToken() external;
    function ex5_testDenyListing() external;
    function ex6_testAllowListing() external;
    function ex7_testDenyListing() external;
    function ex8_testTier1Listing() external;
    function ex9_testTier2Listing() external;
    function ex10_allInOne() external;
}

/// @title AllInOneSolution
/// @notice Completes exercises 1 through 10 of the ERC20 101 workshop in a single transaction.
contract AllInOneSolution is IAllInOneSolution {
    error OnlyEvaluator();

    IEvaluator public immutable evaluator;
    ExerciceSolution public deployedSolution;

    constructor(address evaluatorAddress) {
        evaluator = IEvaluator(evaluatorAddress);
    }

    /// @notice Entry point to trigger `evaluator.ex10_allInOne()` so this contract receives all 22 TD points.
    function run() external {
        evaluator.ex10_allInOne();
    }

    /// @notice Called back by `Evaluator.ex10_allInOne()` to complete exercises 1 through 9 atomically.
    function completeWorkshop() external override {
        if (msg.sender != address(evaluator)) revert OnlyEvaluator();

        // Ex1: Request random ticker and initial supply
        evaluator.ex1_getTickerAndSupply();
        string memory ticker = evaluator.readTicker(address(this));
        uint256 supply = evaluator.readSupply(address(this));

        // Deploy solution ERC-20 matching assigned ticker and supply
        ExerciceSolution solution = new ExerciceSolution(ticker, ticker, supply);
        deployedSolution = solution;

        // Ex2: Submit contract and verify ticker, supply, allowance, balanceOf, approve
        evaluator.submitExercice(solution);
        evaluator.ex2_testErc20TickerAndSupply();

        // Ex3 & Ex4: Open faucet claim and proportional token purchase
        evaluator.ex3_testGetToken();
        evaluator.ex4_testBuyToken();

        // Ex5: Enable allowlist and confirm Evaluator is denied
        solution.setAllowlistEnabled(true);
        evaluator.ex5_testDenyListing();

        // Ex6: Whitelist Evaluator and confirm getToken() succeeds
        solution.setAllowlist(address(evaluator), true);
        evaluator.ex6_testAllowListing();

        // Ex7: Remove Evaluator from allowlist, enable tiers, and confirm buyToken() is denied
        solution.setAllowlist(address(evaluator), false);
        solution.setTierEnabled(true);
        evaluator.ex7_testDenyListing();

        // Ex8: Whitelist Evaluator at tier 1 and purchase tokens
        solution.setAllowlist(address(evaluator), true);
        solution.setCustomerTier(address(evaluator), 1);
        evaluator.ex8_testTier1Listing();

        // Ex9: Upgrade Evaluator to tier 2 and purchase 2x tokens for the same ETH
        solution.setCustomerTier(address(evaluator), 2);
        evaluator.ex9_testTier2Listing();
    }
}

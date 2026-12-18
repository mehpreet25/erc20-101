// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ERC20Base} from "../src/ERC20Base.sol";
import {ExerciceSolution} from "../src/ExerciceSolution.sol";
import {AllInOneSolution} from "../src/AllInOneSolution.sol";
import {ERC20TD} from "./mocks/ERC20TD.sol";
import {Evaluator} from "./mocks/Evaluator.sol";

contract ExerciceSolutionTest is Test {
    ERC20TD public tdToken;
    Evaluator public evaluator;

    address public student = makeAddr("student");
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    function setUp() public {
        tdToken = new ERC20TD("TD-ERC20-101", "TD-ERC20-101", 0);
        evaluator = new Evaluator(tdToken);
        tdToken.setTeacher(address(evaluator), true);

        uint256[20] memory supplies;
        string[20] memory tickers;
        for (uint256 i = 0; i < 20; i++) {
            supplies[i] = 1_000_000 + i * 123_456;
            tickers[i] = string(abi.encodePacked("TK", vm.toString(i)));
        }
        evaluator.setRandomTickersAndSupply(supplies, tickers);

        // Fund evaluator so it can purchase tokens during ex4, ex8, ex9, and ex10
        vm.deal(address(evaluator), 10 ether);
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    function test_FullWorkshopFlow_Ex1ToEx9() public {
        vm.startPrank(student);

        // Ex1: Receive random ticker and supply
        evaluator.ex1_getTickerAndSupply();
        string memory ticker = evaluator.readTicker(student);
        uint256 supply = evaluator.readSupply(student);
        assertTrue(evaluator.exerciceProgression(student, 1));
        assertEq(tdToken.balanceOf(student), 1 * 1e18);

        // Deploy ExerciceSolution matching assigned ticker and supply
        ExerciceSolution solution = new ExerciceSolution(ticker, ticker, supply);
        assertEq(solution.symbol(), ticker);
        assertEq(solution.totalSupply(), supply);
        assertEq(solution.balanceOf(student), supply);

        // Submit exercise (awards 5 setup/create/deploy pts) + Ex2 (2 pts)
        evaluator.submitExercice(solution);
        assertEq(tdToken.balanceOf(student), 6 * 1e18);
        evaluator.ex2_testErc20TickerAndSupply();
        assertEq(tdToken.balanceOf(student), 8 * 1e18);

        // Ex3: Free token claim (2 pts)
        evaluator.ex3_testGetToken();
        assertEq(tdToken.balanceOf(student), 10 * 1e18);

        // Ex4: Proportional buyToken (2 pts)
        evaluator.ex4_testBuyToken();
        assertEq(tdToken.balanceOf(student), 12 * 1e18);

        // Ex5: Enable allowlist and verify Evaluator is denied (1 pt)
        solution.setAllowlistEnabled(true);
        evaluator.ex5_testDenyListing();
        assertEq(tdToken.balanceOf(student), 13 * 1e18);

        // Ex6: Whitelist Evaluator and verify getToken() succeeds (2 pts)
        solution.setAllowlist(address(evaluator), true);
        evaluator.ex6_testAllowListing();
        assertEq(tdToken.balanceOf(student), 15 * 1e18);

        // Ex7: Remove from allowlist, enable tiers, verify buyToken() is denied (1 pt)
        solution.setAllowlist(address(evaluator), false);
        solution.setTierEnabled(true);
        evaluator.ex7_testDenyListing();
        assertEq(tdToken.balanceOf(student), 16 * 1e18);

        // Ex8: Whitelist Evaluator at tier 1 (2 pts)
        solution.setAllowlist(address(evaluator), true);
        solution.setCustomerTier(address(evaluator), 1);
        evaluator.ex8_testTier1Listing();
        assertEq(tdToken.balanceOf(student), 18 * 1e18);

        // Ex9: Upgrade Evaluator to tier 2 (2x tokens for same ETH) (2 pts)
        solution.setCustomerTier(address(evaluator), 2);
        evaluator.ex9_testTier2Listing();
        assertEq(tdToken.balanceOf(student), 20 * 1e18);

        for (uint256 i = 0; i <= 9; i++) {
            assertTrue(evaluator.exerciceProgression(student, i));
        }

        // Verify owner can withdraw ETH paid into ExerciceSolution
        uint256 contractEth = address(solution).balance;
        assertGt(contractEth, 0);
        uint256 studentEthBefore = student.balance;
        solution.withdraw(payable(student));
        assertEq(address(solution).balance, 0);
        assertEq(student.balance, studentEthBefore + contractEth);

        vm.stopPrank();
    }

    function test_Ex10_AllInOneSingleTransaction() public {
        AllInOneSolution allInOne = new AllInOneSolution(address(evaluator));
        allInOne.run();

        for (uint256 i = 0; i <= 10; i++) {
            assertTrue(evaluator.exerciceProgression(address(allInOne), i));
        }

        assertEq(tdToken.balanceOf(address(allInOne)), 22 * 1e18);
    }

    function test_AllInOne_RevertsIfCalledDirectly() public {
        AllInOneSolution allInOne = new AllInOneSolution(address(evaluator));
        vm.expectRevert(AllInOneSolution.OnlyEvaluator.selector);
        allInOne.completeWorkshop();
    }

    function test_ERC20Basics_TransferApproveTransferFrom() public {
        ExerciceSolution token = new ExerciceSolution("Workshop Token", "WKT", 1_000 * 1e18);
        assertEq(token.name(), "Workshop Token");
        assertEq(token.symbol(), "WKT");
        assertEq(token.decimals(), 18);
        assertEq(token.totalSupply(), 1_000 * 1e18);

        token.transfer(alice, 250 * 1e18);
        assertEq(token.balanceOf(alice), 250 * 1e18);

        vm.prank(alice);
        token.approve(bob, 100 * 1e18);
        assertEq(token.allowance(alice, bob), 100 * 1e18);

        vm.prank(bob);
        token.transferFrom(alice, bob, 40 * 1e18);
        assertEq(token.balanceOf(bob), 40 * 1e18);
        assertEq(token.allowance(alice, bob), 60 * 1e18);

        // Infinite allowance does not decrease
        vm.prank(alice);
        token.approve(bob, type(uint256).max);
        vm.prank(bob);
        token.transferFrom(alice, bob, 10 * 1e18);
        assertEq(token.allowance(alice, bob), type(uint256).max);
    }

    function test_ERC20Reverts() public {
        ExerciceSolution token = new ExerciceSolution("Workshop Token", "WKT", 100 * 1e18);

        vm.expectRevert(abi.encodeWithSelector(ERC20Base.ERC20InvalidReceiver.selector, address(0)));
        token.transfer(address(0), 1);

        vm.expectRevert(abi.encodeWithSelector(ERC20Base.ERC20InsufficientBalance.selector, alice, 0, 1));
        vm.prank(alice);
        token.transfer(bob, 1);

        vm.expectRevert(abi.encodeWithSelector(ERC20Base.ERC20InsufficientAllowance.selector, bob, 0, 1));
        vm.prank(bob);
        token.transferFrom(address(this), bob, 1);

        vm.expectRevert(abi.encodeWithSelector(ERC20Base.ERC20InvalidSpender.selector, address(0)));
        token.approve(address(0), 10);
    }

    function test_AccessControlAndValidation() public {
        ExerciceSolution token = new ExerciceSolution("Workshop Token", "WKT", 0);

        vm.startPrank(alice);
        vm.expectRevert(ExerciceSolution.OnlyOwner.selector);
        token.setAllowlist(alice, true);

        vm.expectRevert(ExerciceSolution.OnlyOwner.selector);
        token.setCustomerTier(alice, 1);

        vm.expectRevert(ExerciceSolution.OnlyOwner.selector);
        token.setAllowlistEnabled(true);

        vm.expectRevert(ExerciceSolution.OnlyOwner.selector);
        token.setTierEnabled(true);

        vm.expectRevert(ExerciceSolution.OnlyOwner.selector);
        token.withdraw(payable(alice));

        vm.expectRevert(ExerciceSolution.ZeroPayment.selector);
        token.buyToken{value: 0}();
        vm.stopPrank();

        // Whitelisted with tier 0 still cannot buy when tier mode is enabled
        token.setAllowlist(alice, true);
        token.setTierEnabled(true);
        vm.expectRevert(abi.encodeWithSelector(ExerciceSolution.InvalidTier.selector, alice));
        vm.prank(alice);
        token.buyToken{value: 0.01 ether}();

        vm.expectRevert(ExerciceSolution.InvalidRecipient.selector);
        token.withdraw(payable(address(0)));
    }

    function testFuzz_BuyToken_Tier2IsDoubleTier1(uint96 rawValue) public {
        uint256 ethAmount = bound(uint256(rawValue), 1, 10 ether);
        vm.deal(alice, ethAmount);
        vm.deal(bob, ethAmount);

        ExerciceSolution token = new ExerciceSolution("Fuzz Token", "FZZ", 0);
        token.setTierEnabled(true);
        token.setAllowlist(alice, true);
        token.setCustomerTier(alice, 1);
        token.setAllowlist(bob, true);
        token.setCustomerTier(bob, 2);

        vm.prank(alice);
        token.buyToken{value: ethAmount}();

        vm.prank(bob);
        token.buyToken{value: ethAmount}();

        assertEq(token.balanceOf(bob), 2 * token.balanceOf(alice));
    }
}

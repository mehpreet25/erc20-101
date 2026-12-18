// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20TD} from "./ERC20TD.sol";
import {IExerciceSolution} from "../../src/interfaces/IExerciceSolution.sol";
import {IAllInOneSolution} from "../../src/interfaces/IAllInOneSolution.sol";

/// @notice Local test copy of `l-henri/erc20-101`'s `Evaluator.sol`.
contract Evaluator {
    mapping(address => bool) public teachers;
    ERC20TD public erc20tdAddress;

    uint256[20] private randomSupplies;
    string[20] private randomTickers;
    uint256 public nextValueStoreRank;

    mapping(address => string) public assignedTicker;
    mapping(address => uint256) public assignedSupply;
    mapping(address => mapping(uint256 => bool)) public exerciceProgression;
    mapping(address => IExerciceSolution) public studentErc20;
    mapping(address => uint256) public ex8Tier1AmountBought;
    mapping(address => bool) public hasBeenPaired;

    event newRandomTickerAndSupply(string ticker, uint256 supply);
    event constructedCorrectly(address erc20Address);

    constructor(ERC20TD _erc20tdAddress) {
        erc20tdAddress = _erc20tdAddress;
        emit constructedCorrectly(address(erc20tdAddress));
    }

    fallback() external payable {}

    receive() external payable {}

    function ex1_getTickerAndSupply() public {
        assignedSupply[msg.sender] = randomSupplies[nextValueStoreRank] * 1000000000000000000;
        assignedTicker[msg.sender] = randomTickers[nextValueStoreRank];

        nextValueStoreRank += 1;
        if (nextValueStoreRank >= 20) {
            nextValueStoreRank = 0;
        }

        if (!exerciceProgression[msg.sender][1]) {
            exerciceProgression[msg.sender][1] = true;
            erc20tdAddress.distributeTokens(msg.sender, 1);
        }
    }

    function ex2_testErc20TickerAndSupply() public {
        require(exerciceProgression[msg.sender][1]);
        require(exerciceProgression[msg.sender][0]);
        require(_compareStrings(assignedTicker[msg.sender], studentErc20[msg.sender].symbol()), "Incorrect ticker");
        require(assignedSupply[msg.sender] == studentErc20[msg.sender].totalSupply(), "Incorrect supply");
        require(
            studentErc20[msg.sender].allowance(address(this), msg.sender) == 0,
            "Allowance not implemented or incorrectly set"
        );
        require(
            studentErc20[msg.sender].balanceOf(address(this)) == 0,
            "BalanceOf not implemented or incorrectly set"
        );
        require(studentErc20[msg.sender].approve(msg.sender, 10), "Approve not implemented");

        if (!exerciceProgression[msg.sender][2]) {
            exerciceProgression[msg.sender][2] = true;
            erc20tdAddress.distributeTokens(msg.sender, 2);
        }
    }

    function ex3_testGetToken() public {
        require(address(studentErc20[msg.sender]) != address(0), "Student ERC20 not registered");

        uint256 initialBalance = studentErc20[msg.sender].balanceOf(address(this));
        studentErc20[msg.sender].getToken();
        uint256 finalBalance = studentErc20[msg.sender].balanceOf(address(this));

        require(initialBalance < finalBalance, "Token balance did not increase");

        if (!exerciceProgression[msg.sender][3]) {
            exerciceProgression[msg.sender][3] = true;
            erc20tdAddress.distributeTokens(msg.sender, 2);
        }
    }

    function ex4_testBuyToken() public {
        _testBuyToken();

        if (!exerciceProgression[msg.sender][4]) {
            exerciceProgression[msg.sender][4] = true;
            erc20tdAddress.distributeTokens(msg.sender, 2);
        }
    }

    function ex5_testDenyListing() public {
        require(address(studentErc20[msg.sender]) != address(0), "Student ERC20 not registered");
        require(!studentErc20[msg.sender].isCustomerWhiteListed(address(this)));

        bool wasBuyAccepted = true;
        try studentErc20[msg.sender].getToken() returns (bool v) {
            wasBuyAccepted = v;
        } catch {
            wasBuyAccepted = false;
        }

        require(!wasBuyAccepted);

        if (!exerciceProgression[msg.sender][5]) {
            exerciceProgression[msg.sender][5] = true;
            erc20tdAddress.distributeTokens(msg.sender, 1);
        }
    }

    function ex6_testAllowListing() public {
        require(address(studentErc20[msg.sender]) != address(0), "Student ERC20 not registered");
        require(exerciceProgression[msg.sender][5]);
        require(studentErc20[msg.sender].isCustomerWhiteListed(address(this)));

        ex3_testGetToken();

        if (!exerciceProgression[msg.sender][6]) {
            exerciceProgression[msg.sender][6] = true;
            erc20tdAddress.distributeTokens(msg.sender, 2);
        }
    }

    function ex7_testDenyListing() public {
        require(address(studentErc20[msg.sender]) != address(0), "Student ERC20 not registered");
        require(!studentErc20[msg.sender].isCustomerWhiteListed(address(this)));
        require(studentErc20[msg.sender].customerTierLevel(address(this)) == 0);

        bool wasBuyAccepted = true;
        try studentErc20[msg.sender].buyToken{value: 0.0001 ether}() returns (bool v) {
            wasBuyAccepted = v;
        } catch {
            wasBuyAccepted = false;
        }

        require(!wasBuyAccepted);

        if (!exerciceProgression[msg.sender][7]) {
            exerciceProgression[msg.sender][7] = true;
            erc20tdAddress.distributeTokens(msg.sender, 1);
        }
    }

    function ex8_testTier1Listing() public {
        require(address(studentErc20[msg.sender]) != address(0), "Student ERC20 not registered");
        require(exerciceProgression[msg.sender][7]);
        require(studentErc20[msg.sender].isCustomerWhiteListed(address(this)));
        require(studentErc20[msg.sender].customerTierLevel(address(this)) == 1);

        ex8Tier1AmountBought[msg.sender] = _testBuyToken();

        if (!exerciceProgression[msg.sender][8]) {
            exerciceProgression[msg.sender][8] = true;
            erc20tdAddress.distributeTokens(msg.sender, 2);
        }
    }

    function ex9_testTier2Listing() public {
        require(address(studentErc20[msg.sender]) != address(0), "Student ERC20 not registered");
        require(exerciceProgression[msg.sender][7]);
        require(studentErc20[msg.sender].isCustomerWhiteListed(address(this)));
        require(studentErc20[msg.sender].customerTierLevel(address(this)) == 2);

        uint256 tier2AmountBought = _testBuyToken();
        require(tier2AmountBought == 2 * ex8Tier1AmountBought[msg.sender]);

        if (!exerciceProgression[msg.sender][9]) {
            exerciceProgression[msg.sender][9] = true;
            erc20tdAddress.distributeTokens(msg.sender, 2);
        }
    }

    function ex10_allInOne() public {
        uint256 initialBalance = erc20tdAddress.balanceOf(msg.sender);
        require(initialBalance == 0, "Solution should start with 0 points");

        IAllInOneSolution callerSolution = IAllInOneSolution(msg.sender);
        callerSolution.completeWorkshop();

        uint256 finalBalance = erc20tdAddress.balanceOf(msg.sender);
        uint256 decimals = erc20tdAddress.decimals();
        require(finalBalance >= 10 ** decimals * 18, "Solution should end with at least 18 points");

        if (!exerciceProgression[msg.sender][10]) {
            exerciceProgression[msg.sender][10] = true;
            erc20tdAddress.distributeTokens(msg.sender, 2);
        }
    }

    modifier onlyTeachers() {
        require(erc20tdAddress.teachers(msg.sender));
        _;
    }

    function submitExercice(IExerciceSolution studentExercice) public {
        require(!hasBeenPaired[address(studentExercice)]);

        studentErc20[msg.sender] = studentExercice;
        hasBeenPaired[address(studentExercice)] = true;
        if (!exerciceProgression[msg.sender][0]) {
            exerciceProgression[msg.sender][0] = true;
            erc20tdAddress.distributeTokens(msg.sender, 2);
            erc20tdAddress.distributeTokens(msg.sender, 2);
            erc20tdAddress.distributeTokens(msg.sender, 1);
        }
    }

    function _compareStrings(string memory a, string memory b) internal pure returns (bool) {
        return (keccak256(abi.encodePacked(a)) == keccak256(abi.encodePacked(b)));
    }

    function _testBuyToken() internal returns (uint256 firstBuyAmount) {
        require(address(studentErc20[msg.sender]) != address(0), "Student ERC20 not registered");

        uint256 initialBalance = studentErc20[msg.sender].balanceOf(address(this));
        studentErc20[msg.sender].buyToken{value: 0.0001 ether}();
        uint256 intermediateBalance = studentErc20[msg.sender].balanceOf(address(this));
        require(initialBalance < intermediateBalance, "Token balance did not increase");

        firstBuyAmount = intermediateBalance - initialBalance;

        studentErc20[msg.sender].buyToken{value: 0.0003 ether}();
        uint256 finalBalance = studentErc20[msg.sender].balanceOf(address(this));
        require(intermediateBalance < finalBalance, "Token balance did not increase");

        uint256 secondBuyAmount = finalBalance - intermediateBalance;
        require(secondBuyAmount > firstBuyAmount, "Second buy amount lower than first");
    }

    function readTicker(address studentAddress) public view returns (string memory) {
        return assignedTicker[studentAddress];
    }

    function readSupply(address studentAddress) public view returns (uint256) {
        return assignedSupply[studentAddress];
    }

    function setRandomTickersAndSupply(uint256[20] memory _randomSupplies, string[20] memory _randomTickers)
        public
        onlyTeachers
    {
        randomSupplies = _randomSupplies;
        randomTickers = _randomTickers;
        nextValueStoreRank = 0;
        for (uint256 i = 0; i < 20; i++) {
            emit newRandomTickerAndSupply(randomTickers[i], randomSupplies[i]);
        }
    }
}

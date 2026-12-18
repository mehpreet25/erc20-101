// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20Base} from "./ERC20Base.sol";
import {IExerciceSolution} from "./interfaces/IExerciceSolution.sol";

/// @title ExerciceSolution
/// @notice Full ERC20 101 workshop solution supporting faucet claims, ETH token sales,
///         allowlisting, and multi-tier purchase multipliers.
contract ExerciceSolution is ERC20Base, IExerciceSolution {
    error OnlyOwner();
    error NotWhitelisted(address caller);
    error InvalidTier(address caller);
    error ZeroPayment();
    error InvalidRecipient();
    error WithdrawFailed();

    /// @notice Tokens minted per unit of wei paid at tier 1 (1,000 tokens per 1 ETH with 18 decimals).
    uint256 public constant BASE_RATE = 1000;

    /// @notice Fixed token amount minted per `getToken()` faucet call.
    uint256 public constant FREE_TOKEN_AMOUNT = 100 * 1e18;

    address public owner;
    bool public allowlistEnabled;
    bool public tierEnabled;

    mapping(address => bool) private _whitelisted;
    mapping(address => uint256) private _tierLevels;

    event AllowlistUpdated(address indexed customer, bool allowed);
    event TierUpdated(address indexed customer, uint256 tierLevel);
    event AllowlistToggled(bool enabled);
    event TierToggled(bool enabled);
    event TokensPurchased(address indexed buyer, uint256 ethPaid, uint256 tokensMinted, uint256 tier);

    modifier onlyOwner() {
        if (msg.sender != owner) revert OnlyOwner();
        _;
    }

    constructor(string memory name_, string memory symbol_, uint256 initialSupply_) ERC20Base(name_, symbol_) {
        owner = msg.sender;
        if (initialSupply_ > 0) {
            _mint(msg.sender, initialSupply_);
        }
    }

    function symbol() public view override(ERC20Base, IExerciceSolution) returns (string memory) {
        return super.symbol();
    }

    /// @notice Distributes a fixed amount of free tokens to the caller.
    ///         When allowlisting is enabled, only whitelisted callers may claim.
    function getToken() external override returns (bool) {
        if (allowlistEnabled && !_whitelisted[msg.sender]) {
            revert NotWhitelisted(msg.sender);
        }

        _mint(msg.sender, FREE_TOKEN_AMOUNT);
        return true;
    }

    /// @notice Sells tokens proportionally to `msg.value`.
    ///         When tier mode is enabled, caller must be whitelisted with tier >= 1,
    ///         and receives `msg.value * BASE_RATE * tier` tokens (tier 2 = 2x tier 1).
    function buyToken() external payable override returns (bool) {
        if (msg.value == 0) revert ZeroPayment();

        uint256 tier = 1;
        if (tierEnabled) {
            if (!_whitelisted[msg.sender]) revert NotWhitelisted(msg.sender);
            tier = _tierLevels[msg.sender];
            if (tier == 0) revert InvalidTier(msg.sender);
        }

        uint256 amount = msg.value * BASE_RATE * tier;
        _mint(msg.sender, amount);

        emit TokensPurchased(msg.sender, msg.value, amount, tier);
        return true;
    }

    function isCustomerWhiteListed(address customerAddress) external view override returns (bool) {
        return _whitelisted[customerAddress];
    }

    function customerTierLevel(address customerAddress) external view override returns (uint256) {
        return _tierLevels[customerAddress];
    }

    function setAllowlist(address customerAddress, bool allowed) external onlyOwner {
        _whitelisted[customerAddress] = allowed;
        emit AllowlistUpdated(customerAddress, allowed);
    }

    function setCustomerTier(address customerAddress, uint256 tierLevel) external onlyOwner {
        _tierLevels[customerAddress] = tierLevel;
        emit TierUpdated(customerAddress, tierLevel);
    }

    function setAllowlistEnabled(bool enabled) external onlyOwner {
        allowlistEnabled = enabled;
        emit AllowlistToggled(enabled);
    }

    function setTierEnabled(bool enabled) external onlyOwner {
        tierEnabled = enabled;
        emit TierToggled(enabled);
    }

    function withdraw(address payable recipient) external onlyOwner {
        if (recipient == address(0)) revert InvalidRecipient();
        (bool success,) = recipient.call{value: address(this).balance}("");
        if (!success) revert WithdrawFailed();
    }
}

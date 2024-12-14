// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title MultiSig
 * @dev multi-signature wallet. requires M-of-N owner confirmations to execute.
 *
 * the pattern: someone proposes a transaction, others confirm, once threshold
 * is met anyone can execute it. pretty standard pattern but writing it
 * from scratch taught me a lot about access control and state machines.
 */
contract MultiSig {
    address[] public owners;
    uint256 public required; // confirmations needed

    struct Transaction {
        address to;
        uint256 value;
        bytes data;
        bool executed;
        uint256 confirmations;
    }

    Transaction[] public transactions;
    mapping(address => bool) public isOwner;
    // txIndex => owner => confirmed
    mapping(uint256 => mapping(address => bool)) public confirmed;

    event Submitted(uint256 indexed txIndex, address indexed proposer, address to, uint256 value);
    event Confirmed(uint256 indexed txIndex, address indexed owner);
    event Revoked(uint256 indexed txIndex, address indexed owner);
    event Executed(uint256 indexed txIndex);

    modifier onlyOwner() {
        require(isOwner[msg.sender], "not owner");
        _;
    }

    modifier txExists(uint256 txIndex) {
        require(txIndex < transactions.length, "tx does not exist");
        _;
    }

    modifier notExecuted(uint256 txIndex) {
        require(!transactions[txIndex].executed, "already executed");
        _;
    }

    constructor(address[] memory _owners, uint256 _required) {
        require(_owners.length >= 2, "need at least 2 owners");
        require(_required >= 1 && _required <= _owners.length, "invalid required count");

        for (uint256 i = 0; i < _owners.length; i++) {
            address owner = _owners[i];
            require(owner != address(0), "zero address");
            require(!isOwner[owner], "duplicate owner");
            isOwner[owner] = true;
            owners.push(owner);
        }
        required = _required;
    }

    receive() external payable {}

    function submit(address _to, uint256 _value, bytes calldata _data)
        external onlyOwner returns (uint256)
    {
        uint256 txIndex = transactions.length;
        transactions.push(Transaction({
            to: _to,
            value: _value,
            data: _data,
            executed: false,
            confirmations: 0
        }));
        emit Submitted(txIndex, msg.sender, _to, _value);
        return txIndex;
    }

    function confirm(uint256 txIndex)
        external onlyOwner txExists(txIndex) notExecuted(txIndex)
    {
        require(!confirmed[txIndex][msg.sender], "already confirmed");
        confirmed[txIndex][msg.sender] = true;
        transactions[txIndex].confirmations++;
        emit Confirmed(txIndex, msg.sender);
    }

    function revoke(uint256 txIndex)
        external onlyOwner txExists(txIndex) notExecuted(txIndex)
    {
        require(confirmed[txIndex][msg.sender], "not confirmed");
        confirmed[txIndex][msg.sender] = false;
        transactions[txIndex].confirmations--;
        emit Revoked(txIndex, msg.sender);
    }

    function execute(uint256 txIndex)
        external onlyOwner txExists(txIndex) notExecuted(txIndex)
    {
        Transaction storage txn = transactions[txIndex];
        require(txn.confirmations >= required, "not enough confirmations");

        txn.executed = true;
        (bool success,) = txn.to.call{value: txn.value}(txn.data);
        require(success, "execution failed");

        emit Executed(txIndex);
    }

    function getTransactionCount() external view returns (uint256) {
        return transactions.length;
    }
}

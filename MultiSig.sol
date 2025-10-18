// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

contract MultiSig {
    address[] public owners;
    uint256 public required;

    constructor(address[] memory _owners, uint _required) {
        require(_owners.length > 0, "at least 1 owner required");
        require(_required > 0, "at least 1 confirmation required");
        require(_required <= _owners.length, "must be more owners than the confirmations");
        owners = _owners;
        required = _required;
    }

    struct Transaction {
        address destination;
        uint value;
        bool executed;
        bytes data;
    }
    mapping(uint => Transaction) public transactions;
    uint public txCount; 

    function transactionCount() public view returns(uint) {
        return txCount;
    }

    function addTransaction(address _to, uint _param, bytes calldata _data) internal returns(uint) {
        uint id = txCount;
        transactions[id] = Transaction({destination: _to, value: _param, executed: false, data: _data});
        txCount++;
        return id;
    }

    mapping(uint => mapping(address => bool)) public confirmations;

    function confirmTransaction(uint _id) public {
        bool isOwner = false;
        for(uint i = 0; i < owners.length; i++) {
            if(msg.sender == owners[i]) isOwner = true;
        }
        require(isOwner, "you are not the owner");
        confirmations[_id][msg.sender] = true;
        if(isConfirmed(_id) == true) executeTransaction(_id);
    }

    function getConfirmationsCount(uint transactionId) public view returns(uint) {
        uint count = 0;
        for(uint i = 0; i < owners.length; i++) {
            if(confirmations[transactionId][owners[i]] == true) count++;
        }
        return count;
    }

    function submitTransaction(address _to, uint _value, bytes calldata _data) external {
        uint id = addTransaction(_to, _value, _data);
        confirmTransaction(id);
    } 

    receive() external payable { }

    function isConfirmed(uint _id) public view returns(bool) {
        return getConfirmationsCount(_id) >= required;
    }

    function executeTransaction(uint _id) public {
        require(isConfirmed(_id) == true, "not confirmed");
        Transaction storage txn = transactions[_id];
        (bool success, ) = txn.destination.call{value: txn.value}(txn.data);
        require(success, "not success");
        txn.executed = true;
    }
}

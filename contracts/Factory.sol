// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./HomeTransaction.sol";

contract Factory {

    HomeTransaction[] public contracts;

    event ContractCreated(address contractAddress);

    function create(
        string memory _homeAddress,
        string memory _zip,
        string memory _city,
        uint _realtorFee,
        uint _price,
        address payable _seller,
        address payable _buyer
    ) external returns (address) {

        HomeTransaction homeTransaction = new HomeTransaction(
            _homeAddress,
            _zip,
            _city,
            _realtorFee,
            _price,
            payable(msg.sender), // Realtor
            _seller,
            _buyer
        );

        contracts.push(homeTransaction);

        emit ContractCreated(address(homeTransaction));

        return address(homeTransaction);
    }

    function getInstance(uint index) external view returns (address) {
        require(index < contracts.length, "Index out of range");
        return address(contracts[index]);
    }

    function getInstanceCount() external view returns (uint) {
        return contracts.length;
    }
}
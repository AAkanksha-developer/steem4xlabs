// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract HomeTransaction {

    uint public constant TIME_BETWEEN_DEPOSIT_AND_FINALIZATION = 5 minutes;
    uint public constant DEPOSIT_PERCENTAGE = 10;

    enum ContractState {
        WaitingSellerSignature,
        WaitingBuyerSignature,
        WaitingRealtorReview,
        WaitingFinalization,
        Finalized,
        Rejected
    }

    ContractState public contractState;

    address payable public realtor;
    address payable public seller;
    address payable public buyer;

    string public homeAddress;
    string public zip;
    string public city;
    uint public realtorFee;
    uint public price;

    uint public deposit;
    uint public finalizeDeadline;

    enum ClosingConditionsReview { Pending, Accepted, Rejected }
    ClosingConditionsReview public closingConditionsReview;

    // Events
    event SellerSigned();
    event BuyerSigned(uint depositAmount);
    event RealtorReviewed(bool accepted);
    event TransactionFinalized();
    event TransactionRejected();

    constructor(
        string memory _homeAddress,
        string memory _zip,
        string memory _city,
        uint _realtorFee,
        uint _price,
        address payable _realtor,
        address payable _seller,
        address payable _buyer
    ) {
        require(_price > 0, "Invalid price");
        require(_price >= _realtorFee, "Realtor fee too high");
        require(_seller != address(0) && _buyer != address(0), "Invalid address");

        realtor = _realtor;
        seller = _seller;
        buyer = _buyer;

        homeAddress = _homeAddress;
        zip = _zip;
        city = _city;

        price = _price;
        realtorFee = _realtorFee;

        contractState = ContractState.WaitingSellerSignature;
        closingConditionsReview = ClosingConditionsReview.Pending;
    }

    function sellerSignContract() external {
        require(msg.sender == seller, "Only seller");
        require(contractState == ContractState.WaitingSellerSignature, "Invalid state");

        contractState = ContractState.WaitingBuyerSignature;

        emit SellerSigned();
    }

    function buyerSignContractAndPayDeposit() external payable {
        require(msg.sender == buyer, "Only buyer");
        require(contractState == ContractState.WaitingBuyerSignature, "Invalid state");

        uint minDeposit = (price * DEPOSIT_PERCENTAGE) / 100;
        require(msg.value >= minDeposit && msg.value <= price, "Invalid deposit");

        deposit = msg.value;
        finalizeDeadline = block.timestamp + TIME_BETWEEN_DEPOSIT_AND_FINALIZATION;

        contractState = ContractState.WaitingRealtorReview;

        emit BuyerSigned(msg.value);
    }

    function realtorReviewedClosingConditions(bool accepted) external {
        require(msg.sender == realtor, "Only realtor");
        require(contractState == ContractState.WaitingRealtorReview, "Invalid state");

        if (accepted) {
            closingConditionsReview = ClosingConditionsReview.Accepted;
            contractState = ContractState.WaitingFinalization;
        } else {
            closingConditionsReview = ClosingConditionsReview.Rejected;
            contractState = ContractState.Rejected;

            payable(buyer).transfer(deposit);
            deposit = 0;
        }

        emit RealtorReviewed(accepted);
    }

    function buyerFinalizeTransaction() external payable {
        require(msg.sender == buyer, "Only buyer");
        require(contractState == ContractState.WaitingFinalization, "Invalid state");

        require(block.timestamp <= finalizeDeadline, "Deadline passed");
        require(deposit > 0, "No deposit");
        require(deposit + msg.value == price, "Incorrect payment");

        contractState = ContractState.Finalized;

        seller.transfer(price - realtorFee);
        realtor.transfer(realtorFee);

        deposit = 0;

        emit TransactionFinalized();
    }

    function withdrawAfterDeadline() external {
        require(contractState == ContractState.WaitingFinalization, "Invalid state");
        require(block.timestamp > finalizeDeadline, "Deadline not passed");

        contractState = ContractState.Rejected;

        payable(buyer).transfer(deposit);
        deposit = 0;

        emit TransactionRejected();
    }

    receive() external payable {
        revert("Direct payments not allowed");
    }
}
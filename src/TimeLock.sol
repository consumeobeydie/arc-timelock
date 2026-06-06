// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

contract TimeLock {
    address public owner;
    uint256 public lockCount;

    enum LockStatus { Active, Released, Cancelled }

    struct Lock {
        uint256 id;
        address beneficiary;
        uint256 amount;
        uint256 releaseTime;
        LockStatus status;
        string description;
    }

    mapping(uint256 => Lock) public locks;

    event FundsLocked(uint256 indexed id, address indexed beneficiary, uint256 amount, uint256 releaseTime);
    event FundsReleased(uint256 indexed id, address indexed beneficiary, uint256 amount);
    event LockCancelled(uint256 indexed id, address indexed cancelledBy);

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner");
        _;
    }

    modifier lockExists(uint256 lockId) {
        require(lockId < lockCount, "Lock does not exist");
        _;
    }

    constructor() {
        owner = msg.sender;
        lockCount = 0;
    }

    function createLock(
        address beneficiary,
        uint256 lockDurationInSeconds,
        string memory description
    ) public payable onlyOwner {
        require(msg.value > 0, "Amount must be greater than zero");
        require(beneficiary != address(0), "Invalid beneficiary");
        require(lockDurationInSeconds > 0, "Duration must be positive");

        uint256 lockId = lockCount;
        locks[lockId] = Lock({
            id: lockId,
            beneficiary: beneficiary,
            amount: msg.value,
            releaseTime: block.timestamp + lockDurationInSeconds,
            status: LockStatus.Active,
            description: description
        });

        lockCount++;
        emit FundsLocked(lockId, beneficiary, msg.value, block.timestamp + lockDurationInSeconds);
    }

    function release(uint256 lockId) public lockExists(lockId) {
        Lock storage lock = locks[lockId];
        require(lock.status == LockStatus.Active, "Lock is not active");
        require(block.timestamp >= lock.releaseTime, "Lock period not ended");
        require(
            msg.sender == lock.beneficiary || msg.sender == owner,
            "Not authorized"
        );

        lock.status = LockStatus.Released;
        uint256 amount = lock.amount;
        lock.amount = 0;

        payable(lock.beneficiary).transfer(amount);
        emit FundsReleased(lockId, lock.beneficiary, amount);
    }

    function cancelLock(uint256 lockId) public onlyOwner lockExists(lockId) {
        Lock storage lock = locks[lockId];
        require(lock.status == LockStatus.Active, "Lock is not active");

        lock.status = LockStatus.Cancelled;
        uint256 amount = lock.amount;
        lock.amount = 0;

        payable(owner).transfer(amount);
        emit LockCancelled(lockId, msg.sender);
    }

    function getLock(uint256 lockId) public view lockExists(lockId)
        returns (
            uint256 id,
            address beneficiary,
            uint256 amount,
            uint256 releaseTime,
            LockStatus status,
            string memory description
        )
    {
        Lock memory lock = locks[lockId];
        return (
            lock.id,
            lock.beneficiary,
            lock.amount,
            lock.releaseTime,
            lock.status,
            lock.description
        );
    }

    function isReleasable(uint256 lockId) public view lockExists(lockId) returns (bool) {
        Lock memory lock = locks[lockId];
        return lock.status == LockStatus.Active && block.timestamp >= lock.releaseTime;
    }

    function getContractBalance() public view returns (uint256) {
        return address(this).balance;
    }
}

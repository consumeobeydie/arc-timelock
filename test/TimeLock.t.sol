// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import "forge-std/Test.sol";
import "../src/TimeLock.sol";

contract TimeLockTest is Test {
    TimeLock timeLock;
    address owner;
    address beneficiary;
    address user;

    function setUp() public {
        owner = address(this);
        beneficiary = address(0x1234);
        user = address(0x5678);
        vm.deal(owner, 100 ether);
        vm.deal(user, 10 ether);
        timeLock = new TimeLock();
    }

    function testInitialState() public view {
        assertEq(timeLock.owner(), owner);
        assertEq(timeLock.lockCount(), 0);
        assertEq(timeLock.getContractBalance(), 0);
    }

    function testCreateLock() public {
        timeLock.createLock{value: 1 ether}(beneficiary, 1 days, "Test Lock");
        assertEq(timeLock.lockCount(), 1);
        assertEq(timeLock.getContractBalance(), 1 ether);
    }

    function testCannotCreateLockWithZeroAmount() public {
        vm.expectRevert("Amount must be greater than zero");
        timeLock.createLock{value: 0}(beneficiary, 1 days, "Test Lock");
    }

    function testCannotCreateLockWithZeroAddress() public {
        vm.expectRevert("Invalid beneficiary");
        timeLock.createLock{value: 1 ether}(address(0), 1 days, "Test Lock");
    }

    function testOnlyOwnerCanCreateLock() public {
        vm.prank(user);
        vm.expectRevert("Only owner");
        timeLock.createLock{value: 1 ether}(beneficiary, 1 days, "Test Lock");
    }

    function testRelease() public {
        timeLock.createLock{value: 1 ether}(beneficiary, 1 days, "Test Lock");
        vm.warp(block.timestamp + 2 days);
        uint256 balanceBefore = beneficiary.balance;
        timeLock.release(0);
        assertEq(beneficiary.balance, balanceBefore + 1 ether);
    }

    function testCannotReleaseBeforeTime() public {
        timeLock.createLock{value: 1 ether}(beneficiary, 1 days, "Test Lock");
        vm.expectRevert("Lock period not ended");
        timeLock.release(0);
    }

    function testBeneficiaryCanRelease() public {
        timeLock.createLock{value: 1 ether}(beneficiary, 1 days, "Test Lock");
        vm.warp(block.timestamp + 2 days);
        uint256 balanceBefore = beneficiary.balance;
        vm.prank(beneficiary);
        timeLock.release(0);
        assertEq(beneficiary.balance, balanceBefore + 1 ether);
    }

    function testCancelLock() public {
        timeLock.createLock{value: 1 ether}(beneficiary, 1 days, "Test Lock");
        uint256 balanceBefore = address(this).balance;
        timeLock.cancelLock(0);
        assertEq(address(this).balance, balanceBefore + 1 ether);
    }

    function testOnlyOwnerCanCancel() public {
        timeLock.createLock{value: 1 ether}(beneficiary, 1 days, "Test Lock");
        vm.prank(user);
        vm.expectRevert("Only owner");
        timeLock.cancelLock(0);
    }

    function testIsReleasable() public {
        timeLock.createLock{value: 1 ether}(beneficiary, 1 days, "Test Lock");
        assertFalse(timeLock.isReleasable(0));
        vm.warp(block.timestamp + 2 days);
        assertTrue(timeLock.isReleasable(0));
    }

    function testFundsLockedEvent() public {
        vm.expectEmit(true, true, true, true);
        emit TimeLock.FundsLocked(0, beneficiary, 1 ether, block.timestamp + 1 days);
        timeLock.createLock{value: 1 ether}(beneficiary, 1 days, "Test Lock");
    }

    function testFundsReleasedEvent() public {
        timeLock.createLock{value: 1 ether}(beneficiary, 1 days, "Test Lock");
        vm.warp(block.timestamp + 2 days);
        vm.expectEmit(true, true, true, true);
        emit TimeLock.FundsReleased(0, beneficiary, 1 ether);
        timeLock.release(0);
    }

    receive() external payable {}
}

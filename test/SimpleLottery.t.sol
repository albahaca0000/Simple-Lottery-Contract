// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import "../src/SimpleLottery.sol";

contract SimpleLotteryTest is Test {
    SimpleLottery lottery;
    address owner = address(0x1);
    address player1 = address(0x2);
    address player2 = address(0x3);
    address nonOwner = address(0x4);

    // Events for testing
    event LotteryStarted();
    event LotteryEntered(address indexed player);
    event WinnerDeclared(address indexed winner, uint256 amount);

    function setUp() public {
        // Deploy the contract with owner
        vm.prank(owner);
        lottery = new SimpleLottery();
        // Deal ETH to players for testing
        vm.deal(player1, 10 ether);
        vm.deal(player2, 10 ether);
        vm.deal(nonOwner, 10 ether);
    }

    // Test constructor initialization
    function testConstructor() view public {
        assertEq(lottery.owner(), owner, "Owner should be set correctly");
        assertEq(lottery.lotteryOpen(), false, "Lottery should start closed");
        assertEq(lottery.entryFee(), 0.01 ether, "Entry fee should be 0.01 ETH");
        assertEq(lottery.getPlayers().length, 0, "Players array should be empty");
        assertEq(lottery.getBalance(), 0, "Initial balance should be 0");
    }

    // Test startLottery by owner
    function testStartLotteryByOwner() public {
        vm.prank(owner);
        vm.expectEmit(true, true, true, true);
        emit LotteryStarted();
        lottery.startLottery();
        assertEq(lottery.lotteryOpen(), true, "Lottery should be open");
    }

    // Test startLottery reverts when already open
    function testRevertWhen_LotteryAlreadyOpen() public {
        vm.prank(owner);
        lottery.startLottery();
        vm.prank(owner);
        vm.expectRevert("Lottery already open");
        lottery.startLottery();
    }

    // Test startLottery reverts for non-owner
    function testRevertIf_NotOwnerStartLottery() public {
        vm.prank(nonOwner);
        vm.expectRevert("Not owner");
        lottery.startLottery();
    }

    // Test enter with sufficient ETH
    function testEnterWithSufficientETH() public {
        vm.prank(owner);
        lottery.startLottery();

        vm.prank(player1);
        vm.expectEmit(true, true, true, true);
        emit LotteryEntered(player1);
        lottery.enter{value: 0.01 ether}();

        address payable[] memory players = lottery.getPlayers();
        assertEq(players.length, 1, "Should have 1 player");
        assertEq(players[0], player1, "Player1 should be in players array");
        assertEq(lottery.getBalance(), 0.01 ether, "Contract balance should be 0.01 ETH");
    }

    // Test enter via receive (fallback) function
    function testEnterViaReceive() public {
        vm.prank(owner);
        lottery.startLottery();

        vm.prank(player1);
        vm.expectEmit(true, true, true, true);
        emit LotteryEntered(player1);
        (bool success,) = address(lottery).call{value: 0.01 ether}("");
        assertTrue(success, "Receive call should succeed");

        address payable[] memory players = lottery.getPlayers();
        assertEq(players.length, 1, "Should have 1 player");
        assertEq(players[0], player1, "Player1 should be in players array");
        assertEq(lottery.getBalance(), 0.01 ether, "Contract balance should be 0.01 ETH");
    }

    // Test enter reverts with insufficient ETH
    function testRevertIf_InsufficientETH() public {
        vm.prank(owner);
        lottery.startLottery();

        vm.prank(player1);
        vm.expectRevert("Not enough ETH to enter");
        lottery.enter{value: 0.009 ether}();
    }

    // Test enter reverts when lottery is closed
    function testRevertWhen_LotteryClosed() public {
        vm.prank(player1);
        vm.expectRevert("Lottery is closed");
        lottery.enter{value: 0.01 ether}();
    }

    // Test endLottery with one player
    function testEndLotteryOnePlayer() public {
        vm.prank(owner);
        lottery.startLottery();

        vm.prank(player1);
        lottery.enter{value: 0.01 ether}();

        uint256 initialBalance = player1.balance;
        vm.prank(owner);
        vm.expectEmit(true, true, true, true);
        emit WinnerDeclared(player1, 0.01 ether);
        lottery.endLottery();

        assertEq(lottery.lotteryOpen(), false, "Lottery should be closed");
        assertEq(lottery.recentWinner(), player1, "Player1 should be winner");
        assertEq(lottery.getPlayers().length, 0, "Players array should be reset");
        assertEq(lottery.getBalance(), 0, "Contract balance should be 0");
        assertEq(player1.balance, initialBalance + 0.01 ether, "Winner should receive prize");
    }

    // Test endLottery with multiple players
    function testEndLotteryMultiplePlayers() public {
        vm.prank(owner);
        lottery.startLottery();

        vm.prank(player1);
        lottery.enter{value: 0.01 ether}();
        vm.prank(player2);
        lottery.enter{value: 0.01 ether}();

        vm.prank(owner);
        lottery.endLottery();

        assertEq(lottery.lotteryOpen(), false, "Lottery should be closed");
        assertTrue(
            lottery.recentWinner() == player1 || lottery.recentWinner() == player2,
            "Winner should be one of the players"
        );
        assertEq(lottery.getPlayers().length, 0, "Players array should be reset");
        assertEq(lottery.getBalance(), 0, "Contract balance should be 0");
    }

    // Test endLottery reverts with no players
    function testRevertIf_NoPlayers() public {
        vm.prank(owner);
        lottery.startLottery();

        vm.prank(owner);
        vm.expectRevert("No players to pick from");
        lottery.endLottery();
    }

    // Test endLottery reverts when closed
    function testRevertWhen_LotteryAlreadyClosed() public {
        vm.prank(owner);
        lottery.startLottery();
        vm.prank(player1);
        lottery.enter{value: 2 ether}();
        vm.prank(owner);
        lottery.endLottery();

        vm.prank(owner);
        vm.expectRevert("Lottery is closed");
        lottery.endLottery();
    }

    // Test endLottery reverts for non-owner
    function testRevertIf_NonOwnerEndLottery() public {
        vm.prank(owner);
        lottery.startLottery();

        vm.prank(nonOwner);
        vm.expectRevert("Not owner");
        lottery.endLottery();
    }

    // Test withdraw by owner when closed
    function testWithdrawByOwner() public {
        // Start the lottery to allow ETH deposits
        vm.prank(owner);
        lottery.startLottery();

        // Send ETH to contract via enter to ensure valid state
        vm.prank(player1);
        lottery.enter{value: 0.01 ether}();

        // Close the lottery
        vm.prank(owner);
        lottery.endLottery();

        // Send additional ETH to contract (simulating mistaken funds)
        vm.deal(address(lottery), 1 ether);

        uint256 initialBalance = owner.balance;
        vm.prank(owner);
        lottery.withdraw();

        assertEq(lottery.getBalance(), 0, "Contract balance should be 0");
        assertEq(owner.balance, initialBalance + 1 ether, "Owner should receive funds");
    }

    // Test withdraw reverts when lottery is open
    function testRevertWhen_WithdrawWhenOpen() public {
        vm.prank(owner);
        lottery.startLottery();

        vm.prank(owner);
        vm.expectRevert("Close lottery first");
        lottery.withdraw();
    }

    // Test withdraw reverts for non-owner
    function testRevertIf_NonOwnerWithdraw() public {
        vm.prank(nonOwner);
        vm.expectRevert("Not owner");
        lottery.withdraw();
    }

    function testRevertIf_WithdrawTransferFails() public {
        // Deploy a contract that rejects ETH transfers
        RevertOnReceive rejector = new RevertOnReceive();
        vm.prank(owner);
        lottery = new SimpleLottery();

        // Change owner to rejector contract
        vm.store(address(lottery), bytes32(0), bytes32(uint256(uint160(address(rejector)))));
        assertEq(lottery.owner(), address(rejector), "Owner should be rejector");

        // Start the lottery to allow ETH deposits
        vm.prank(address(rejector));
        lottery.startLottery();

        // Send some ETH to contract via enter
        vm.prank(player1);
        (bool success,) = address(lottery).call{value: 1 ether}("");
        assertTrue(success, "Sending ETH should succeed");

        // Close the lottery to allow withdrawal
        vm.prank(address(rejector));
        lottery.endLottery();

        // Try to withdraw
        vm.prank(address(rejector));
        vm.expectRevert("Withdraw failed");
        lottery.withdraw();
    }

    // Test random function (basic sanity check)
    function testRandomFunction() public {
        vm.prank(owner);
        lottery.startLottery();

        vm.prank(player1);
        lottery.enter{value: 0.01 ether}();

        uint256 randomValue = lottery.random();
        assertTrue(randomValue != 0, "Random value should not be 0");
    }

    // Test getPlayers and getBalance
    function testGetters() public {
        vm.prank(owner);
        lottery.startLottery();

        vm.prank(player1);
        lottery.enter{value: 0.01 ether}();

        address payable[] memory players = lottery.getPlayers();
        assertEq(players.length, 1, "Should return 1 player");
        assertEq(players[0], player1, "Player1 should be in players array");
        assertEq(lottery.getBalance(), 0.01 ether, "Balance should be 0.01 ETH");
    }
}

// Helper contract to simulate transfer failure
contract RevertOnReceive {
    receive() external payable {
        revert("Reject ETH");
    }
}

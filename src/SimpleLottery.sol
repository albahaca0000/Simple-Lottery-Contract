// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract SimpleLottery {
    address public owner;
    address payable[] public players;
    address public recentWinner;

    uint256 public entryFee = 0.01 ether;
    bool public lotteryOpen;

    event LotteryStarted();
    event LotteryEntered(address indexed player);
    event WinnerDeclared(address indexed winner, uint256 amount);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    modifier whenOpen() {
        require(lotteryOpen, "Lottery is closed");
        _;
    }

    constructor() {
        owner = msg.sender;
        lotteryOpen = false;
    }

    // Owner starts the lottery
    function startLottery() external onlyOwner {
        require(!lotteryOpen, "Lottery already open");
        lotteryOpen = true;
        emit LotteryStarted();
    }

    // Player enters by sending ETH
    function enter() public payable whenOpen {
        require(msg.value >= entryFee, "Not enough ETH to enter");

        players.push(payable(msg.sender));
        emit LotteryEntered(msg.sender);
    }

    // Owner ends the lottery and picks a winner
    function endLottery() external onlyOwner whenOpen {
        require(players.length > 0, "No players to pick from");

        lotteryOpen = false;

        // Generate pseudo-random number
        uint256 randomIndex = random() % players.length;
        recentWinner = players[randomIndex];

        uint256 prize = address(this).balance;

        // Transfer prize to winner
        (bool success,) = recentWinner.call{value: prize}("");
        require(success, "Transfer to winner failed");

        emit WinnerDeclared(recentWinner, prize);

        // Reset players array for next lottery
        delete players;
    }

    // Simple pseudo-random function (NOT secure, only for learning)
    function random() public view returns (uint256) {
        return uint256(keccak256(abi.encodePacked(block.timestamp, block.prevrandao, players.length)));
    }

    // Get current players
    function getPlayers() external view returns (address payable[] memory) {
        return players;
    }

    // Get contract balance
    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }

    // Owner can withdraw mistakenly sent funds when lottery closed
    function withdraw() external onlyOwner {
        require(!lotteryOpen, "Close lottery first");
        uint256 balance = address(this).balance;
        (bool success,) = payable(owner).call{value: balance}("");
        require(success, "Withdraw failed");
    }

    // Fallback to accept ETH for entry
    receive() external payable {
        enter();
    }
}

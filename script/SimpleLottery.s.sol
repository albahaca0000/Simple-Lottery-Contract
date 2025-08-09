// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console} from "forge-std/Script.sol";
import {SimpleLottery} from "../src/SimpleLottery.sol";

contract SimpleLotteryScript is Script {
   

    function setUp() public {}

    function run() public {
        vm.startBroadcast();

        new SimpleLottery();

        vm.stopBroadcast();
    }
}

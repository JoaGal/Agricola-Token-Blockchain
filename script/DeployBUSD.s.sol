// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {BUSD} from "../src/BUSD.sol"; // ajustá la ruta si tu BUSD está en otro lado

contract DeployBUSD is Script {
    function run() external {
        vm.startBroadcast();
        new BUSD();
        vm.stopBroadcast();
    }
}
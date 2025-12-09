// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {CCNFT} from "../src/CCNFT.sol";

contract DeployCCNFT is Script {
    function run() external {
        vm.startBroadcast();

        address fundsToken     = address(0x0000000000000000000000000000000000000001);
        address fundsCollector = address(0xa3a12e28e6f70dfdbe452d6e207356de60913d02);
        address feesCollector  = address(0xa3a12e28e6f70dfdbe452d6e207356de60913d02);

        new CCNFT(
            "CCNFT",
            "CCN",
            fundsToken,
            fundsCollector,
            feesCollector
        );

        vm.stopBroadcast();

    }
}
// Implementación de un token ERC721
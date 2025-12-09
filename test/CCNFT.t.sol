// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {BUSD} from "../src/BUSD.sol";
import {CCNFT} from "../src/CCNFT.sol";

// Definición del contrato de prueba CCNFTTest que hereda de Test. 
// Declaración de direcciones y dos instancias de contratos (BUSD y CCNFT).

contract CCNFTTest is Test {
    address deployer;
    address c1;
    address c2;
    address funds;
    address fees;
    BUSD busd;
    CCNFT ccnft;

// Ejecución antes de cada prueba. 
// Inicializar las direcciones y desplgar las instancias de BUSD y CCNFT.
    function setUp() public {
        deployer = address(this); // 
        c1 = address(0x1); // convirte esto en una direccion eth
        c2 = address(0x2);
        funds = address(0x3);
        fees = address(0x4);

        busd = new BUSD();

        // Deploy del contrato CCNFT
        ccnft = new CCNFT(
            "CCNFT",
            "CCN",
            address(busd),
            funds,
            fees
        );
    }

// Prueba de "setFundsCollector" del contrato CCNFT. 
// Llamar al método y despues verificar que el valor se haya establecido correctamente.
    function testSetFundsCollector() public {
        address newFunds = address(0x10);
        ccnft.setFundsCollector(newFunds);
        assertEq(ccnft.fundsCollector(), newFunds);
    }


// Prueba de "setFeesCollector" del contrato CCNFT
// Verificar que el valor se haya establecido correctamente.
    function testSetFeesCollector() public {
        address newFees = address(0x20);
        ccnft.setFeesCollector(newFees);
        assertEq(ccnft.feesCollector(), newFees);
    }

// Prueba de "setProfitToPay" del contrato CCNFT
// Verificar que el valor se haya establecido correctamente.
    function testSetProfitToPay() public {
        uint32 profit = 1500; // 15% en basis points
        ccnft.setProfitToPay(profit);
        assertEq(ccnft.profitToPay(), profit);
    }

// Prueba de "setCanBuy" primero estableciéndolo en true y verificando que se establezca correctamente.
// Despues establecerlo en false verificando nuevamente.
    function testSetCanBuy() public {
        ccnft.setCanBuy(true);
        assertTrue(ccnft.canBuy());

        ccnft.setCanBuy(false);
        assertFalse(ccnft.canBuy());
    }

// Prueba de método "setCanTrade". Similar a "testSetCanBuy".
    function testSetCanTrade() public {
        ccnft.setCanTrade(true);
        assertTrue(ccnft.canTrade());

        ccnft.setCanTrade(false);
        assertFalse(ccnft.canTrade());
    }

// Prueba de método "setCanClaim". Similar a "testSetCanBuy".
    function testSetCanClaim() public {
        ccnft.setCanClaim(true);
        assertTrue(ccnft.canClaim());

        ccnft.setCanClaim(false);
        assertFalse(ccnft.canClaim());
    }

// Prueba de "setMaxValueToRaise" con diferentes valores.
// Verifica que se establezcan correctamente.
    function testSetMaxValueToRaise() public {
        uint256 v1 = 1_000 ether;
        uint256 v2 = 5_000 ether;

        ccnft.setMaxValueToRaise(v1);
        assertEq(ccnft.maxValueToRaise(), v1);

        ccnft.setMaxValueToRaise(v2);
        assertEq(ccnft.maxValueToRaise(), v2);
    }

// Prueba de "addValidValues" añadiendo diferentes valores.
// Verificar que se hayan añadido correctamente.
    function testAddValidValues() public {
        uint256 v1 = 100 ether;
        uint256 v2 = 250 ether;

        ccnft.addValidValues(v1);
        ccnft.addValidValues(v2);

        assertTrue(ccnft.validValues(v1));
        assertTrue(ccnft.validValues(v2));
        assertFalse(ccnft.validValues(999 ether)); // uno que no agregamos
    }

// Prueba de "setMaxBatchCount".
// Verifica que el valor se haya establecido correctamente.
    function testSetMaxBatchCount() public {
        uint16 count = 50;
        ccnft.setMaxBatchCount(count);
        assertEq(ccnft.maxBatchCount(), count);
    }

// Prueba de "setBuyFee".
// Verificar que el valor se haya establecido correctamente.
    function testSetBuyFee() public {
        uint16 fee = 200; // 2%
        ccnft.setBuyFee(fee);
        assertEq(ccnft.buyFee(), fee);
    }

// Prueba de "setTradeFee".
// Verificar que el valor se haya establecido correctamente.
    function testSetTradeFee() public {
        uint16 fee = 300; // 3%
        ccnft.setTradeFee(fee);
        assertEq(ccnft.tradeFee(), fee);
    }

// Prueba de que no se pueda comerciar cuando canTrade es false.
// Verificar que se lance un error esperado.
    function testCannotTradeWhenCanTradeIsFalse() public {
        // Aseguramos que canTrade sea false
        ccnft.setCanTrade(false);

        vm.expectRevert(bytes("Trading is disabled"));
        ccnft.trade(0); // cualquier tokenId
    }

// Prueba que no se pueda comerciar con un token que no existe, incluso si canTrade es true. 
// Verificar que se lance un error esperado.
    function testCannotTradeWhenTokenDoesNotExist() public {
        // Habilitamos trade
        ccnft.setCanTrade(true);

        uint256 nonExistingTokenId = 999;

        vm.expectRevert(bytes("Token does not exist"));
        ccnft.trade(nonExistingTokenId);
    }
}

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
// import "@openzeppelin/contracts/token/ERC721/extensions/ERC721Enumerable.sol";
// import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
// import "@openzeppelin/contracts/utils/Counters.sol";
// import "@openzeppelin/contracts/access/Ownable.sol";
// import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

import {ERC721} from "lib/openzeppelin-contracts/contracts/token/ERC721/ERC721.sol";
import {ERC721Enumerable} from "lib/openzeppelin-contracts/contracts/token/ERC721/extensions/ERC721Enumerable.sol";
import {IERC20} from "lib/openzeppelin-contracts/contracts/token/ERC20/IERC20.sol";
import {IERC721} from "lib/openzeppelin-contracts/contracts/token/ERC721/IERC721.sol";
import {Counters} from "lib/openzeppelin-contracts/contracts/utils/Counters.sol";
import {Ownable} from "lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "lib/openzeppelin-contracts/contracts/security/ReentrancyGuard.sol";


contract CCNFT is ERC721Enumerable, Ownable, ReentrancyGuard {

//EVENTOS
// indexed: Permiten realizar búsquedas en los registros de eventos.
    //* =======================
    //*        EVENTOS
    //* =======================
// Compra NFTs
    event Buy(address indexed buyer, uint256 indexed tokenId, uint256 value); 
// buyer: La dirección del comprador.
// tokenId: El ID único del NFT comprado.
// value: El valor asociado al NFT comprado.

// Reclamamo NFTs.
    event Claim(address indexed claimer, uint256 indexed tokenId);
// claimer: La dirección del usuario que reclama los NFTs.
// tokenId: El ID único del NFT reclamado.

// Transferencia de NFT de un usuario a otro.
    event Trade(address indexed buyer, address indexed seller, uint256 indexed tokenId, uint256 value);
// buyer: La dirección del comprador del NFT.
// seller: La dirección del vendedor del NFT.
// tokenId: El ID único del NFT que se transfiere.
// value: El valor pagado por el comprador al vendedor por el NFT (No indexed).

// Venta de un NFT.
    event PutOnSale(uint256 indexed tokenId, uint256 price);
// tokenId: El ID único del NFT que se pone en venta.
// price: El precio al cual se pone en venta el NFT (No indexed).
    //* =======================
    //*       ESTRUCTURAS
    //* =======================
// Estructura del estado de venta de un NFT.
    struct TokenSale {
        bool onSale; // Indicamos si el NFT está en venta.
        uint256 price; // Indicamos el precio del NFT si está en venta.
    }

// Biblioteca Counters de OpenZeppelin para manejar contadores de manera segura.
    using Counters for Counters.Counter; 

// Contador para asignar IDs únicos a cada NFT que se crea.
    Counters.Counter private tokenIdTracker;

// Mapeo del ID de un token (NFT) a un valor específico.
    mapping(uint256 => uint256) public values;

// Mapeo de un valor a un booleano para indicar si el valor es válido o no.
    mapping(uint256 => bool) public validValues;

// Mapeo del ID de un token (NFT) a su estado de venta (TokenSale).
    mapping(uint256 => TokenSale) public tokensOnSale;

// Lista que contiene los IDs de los NFTs que están actualmente en venta.
    uint256[] public listTokensOnSale;
    
    address public fundsCollector; // Dirección de los fondos de las ventas de los NFTs
    address public feesCollector; // Dirección de las tarifas de transacción (compra y venta de los NFTs)

    bool public canBuy; // Booleano que indica si las compras de NFTs están permitidas.
    bool public canClaim; // Booleano que indica si la reclamación (quitar) de NFTs está permitida.
    bool public canTrade; // Booleano que indica si la transferencia de NFTs está permitida.

    uint256 public totalValue; // Valor total acumulado de todos los NFTs en circulación.
    uint256 public maxValueToRaise; // Valor máximo permitido para recaudar a través de compras de NFTs.

    uint16 public buyFee; // Tarifa aplicada a las compras de NFTs.
    uint16 public tradeFee; // Tarifa aplicada a las transferencias de NFTs.
    
    uint16 public maxBatchCount; // Límite en la cantidad de NFTs por operación (evitar exceder el límite de gas en una transacción).

    uint32 public profitToPay; // Porcentaje adicional a pagar en las reclamaciones.


// Referencia al contrato ERC20 manejador de fondos. 
    IERC20 public fundsToken;
    //* =======================
    //*      CONSTRUCTOR
    //* =======================
// Constructor (nombre y símbolo del NFT).    
    constructor(string memory name, string memory symbol, address _fundsToken, address _fundsCollector, address _feesCollector) 
        ERC721(name, symbol){
            require(_fundsToken != address(0), "Invalid funds token");
            require(_fundsCollector != address(0), "Invalid funds collector");
            require(_feesCollector != address(0), "Invalid fees collector");

            fundsToken = IERC20(_fundsToken);
            fundsCollector = _fundsCollector;
            feesCollector = _feesCollector;

            // Valores por defecto que podés ajustar luego
            maxBatchCount = 50;
            canBuy = false;
            canClaim = false;
            canTrade = false;
        }


    //!EXPLICACION DE BUY
    //* =======================
    //*    FUNCION BUY
    //* =======================
    // Parametro value (valor de cada NFT a comprar) Parametro amount (cantidad de NFTs a comprar)
    function buy(uint256 value, uint256 amount) external nonReentrant {
        require(canBuy, "Buying is disabled"); // Verficación permisos de compra de NFTs
        require(amount > 0 && amount <= maxBatchCount, "Invalid amount"); // Verficación de la cantidad de NFTs a comprar
        require(validValues[value], "Value not allowed"); // Verificacón de valor válido (debe estar en el mapeo validValues)

        uint256 totalPurchaseValue = value * amount;
        require(totalValue + totalPurchaseValue <= maxValueToRaise, "Max value to raise exceeded"); // Verificacón del valor total después de la compra (sin exeder máximo permitido)

        totalValue += totalPurchaseValue; // Incremento total acumulado

        for (uint256 i = 0; i < amount; i++) { // Para mintear la cantidad especificada de NFTs.
            uint256 tokenId = tokenIdTracker.current();
            values[tokenId] = value; // Asignar el valor del NFT al tokenId actual "current()" en el mapeo values.
            _safeMint(_msgSender(), tokenId); // Minteo de NFT y asignación al msg.sender.
            emit Buy(_msgSender(), tokenId, value); // Evento Buy con el comprador, el tokenId y el valor del NFT.
            tokenIdTracker.increment(); // Incremento del contador tokenIdTracker (NFT deben tener un tokenId único).        
        }

// Transfencia de fondos desde el comprador (_msgSender()) al recolector de fondos (fundsCollector) por el valor total de los NFTs comprados. 
        if (!fundsToken.transferFrom(_msgSender(), fundsCollector, totalPurchaseValue)) {
            revert("Cannot send funds tokens"); // Incluir un mensaje de falla.
        }

// Transferencia de tarifas de compra desde el comprador (_msgSender()) al recolector de tarifas (feesCollector).
// Tarifa = fracción del valor total de la compra (value * amount * buyFee / 10000).
        uint256 feeAmount = (totalPurchaseValue * buyFee) / 10000;
        if (!fundsToken.transferFrom(_msgSender(), feesCollector, feeAmount)) {
            revert("Cannot send fees tokens"); // Incluir un mensaje de falla.
        }
    } 

    //* =======================
    //*    FUNCION CLAIM
    //* =======================
    //!EXPLICACION DE CLAIM
// Parámetros: Lista de IDs de tokens de reclamo (utilizar calldata).
    function claim(uint256[] calldata listTokenId) external nonReentrant {

        require(canClaim, "Claiming is disabled"); // Verificacón habilitación de "reclamo" (canClaim)
        require(listTokenId.length > 0 && listTokenId.length <= maxBatchCount, "Invalid claim amount"); // Verificacón de la cantidad de tokens a reclamar)

        uint256 claimValue = 0; // Inicializacion de claimValue a 0.
        TokenSale storage tokenSale; // Variable tokenSale.
        for (uint256 i = 0; i < listTokenId.length; i++) { // Bucle para iterar a través de cada token ID en listTokenId.

            uint256 tokenId = listTokenId[i];

			require(_exists(tokenId), "Token does not exist"); // Verificacón listTokenId[i] exista
            require(ownerOf(tokenId) == _msgSender(), "Only owner can Claim"); // Verificacón que el llamador sea el propietario del token

            claimValue += values[tokenId]; // Suma de el valor del token al claimValue acumulado.
            values[tokenId] = 0; // Reseteo del valor del token a 0.

 
            tokenSale = tokensOnSale[tokenId]; // Acceso a la información de venta del token
            tokenSale.onSale = false; // Desactivacion del estado de venta.
            tokenSale.price = 0; // Desactivacion del estado de venta.

            removeFromArray(tokenId); // Remover el token de la lista de tokens en venta.           
            _burn(tokenId); // Quemar el token, eliminándolo permanentemente de la circulación.
            emit Claim(_msgSender(), tokenId); // Registrar el ID y propietario del token reclamado.
        }
        totalValue -= claimValue; // Reducir el totalValue acumulado.

        uint256 payout = claimValue + (claimValue * profitToPay) / 10000; // Calculo del monto total a transferir (claimValue + profit).
        if (!fundsToken.transferFrom(fundsCollector, _msgSender(), payout)) { // Transferir los fondos desde fundsCollector al (_msgSender()).
            revert("cannot send funds");
        }
    }   


    //* =======================
    //*    FUNCION TRADE
    //* =======================
    function trade(uint256 tokenId) external nonReentrant { // Parámetro: ID del token.
        require(canTrade, "Trading is disabled");
        require(_exists(tokenId), "Token does not exist");

        address buyer = _msgSender();
        address seller = ownerOf(tokenId);
        require(buyer != seller, "Buyer is the Seller"); // Verificamos que el comprador no sea el propietario actual

        TokenSale storage tokenSale = tokensOnSale[tokenId]; // Estado de venta del NFT.

        require(tokenSale.onSale, "Token not On Sale"); // Verifica que el NFT esté actualmente en venta

        uint256 price = tokenSale.price;
        if (!fundsToken.transferFrom(buyer, seller, price)) { // Transferencia del precio de venta del comprador al propietario actual
            revert("Cannot send trade funds"); // Incluir un mensaje de falla.
        }

        uint256 feeAmount = (price * tradeFee) / 10000;
        if (feeAmount > 0) { // Transferencia de tarifa de comercio.
            if (!fundsToken.transferFrom(buyer, feesCollector, feeAmount)) {
                revert("Cannot send trade fee");
            }
        }
  
        emit Trade(buyer, seller, tokenId, price); // Registro de dirección del comprador, dirección del vendedor, tokenId, y precio de venta.  

        _safeTransfer(seller, buyer, tokenId, ""); // Transferencia del NFT del propietario actual al comprador.

        tokenSale.onSale = false; // NFT no disponible para la venta.
        tokenSale.price = 0; // Reseteo del precio de venta del NFT.
        removeFromArray(tokenId); // Remover el tokenId de la lista de NFTs en venta
    }


    //* =======================
    //*    FUNCION PUTONSALE
    //* =======================
// Función para poner en venta un NFT.
    function putOnSale(uint256 tokenId, uint256 price) external { // Parámetros: ID y precio del token.
        require(canTrade, "Trading is disabled"); // Verificación de operaciones de comercio (canTrade). Incluir un mensaje de falla.

        require(_exists(tokenId), "Token does not exist"); // Verificción de existencia del tokenId mediante "_exists". Incluir un mensaje de falla.

        require(ownerOf(tokenId) == _msgSender(), "Only owner can put on sale"); // Verificción remitente de la transacción es propietario del token. Incluir un mensaje de falla.

        require(price > 0, "Invalid price");

        TokenSale storage tokenSale = tokensOnSale[tokenId]; // Variable de almacenamiento de datos para el token.

        tokenSale.onSale = true; // Indicar que el token está en venta.
        tokenSale.price = price; // Indicar precio de venta del token.

        addToArray(tokenId); // Añadir token a la lista.
        
        emit PutOnSale(tokenId, price); // Notificar que el token ha sido puesto a la venta (token y precio).
    }

    //* =======================
    //*        SETTERS
    //* =======================

// Utilización del token ERC20 para transacciones.
    function setFundsToken(address token) external onlyOwner { // Parámetro, token: Que va a ser la Dirección del contrato del token ERC20.                                                      
        require(token != address(0), "Invalid funds token"); // La dirección no puede ser la dirección cero (address(0)). Incluir un mensaje de falla.
        fundsToken = IERC20(token); // Contrato ERC20 a variable fundsToken.
    }

// Dirección para colectar los fondos de las ventas de NFTs.
    function setFundsCollector(address _address) external onlyOwner { // Parámetro, dirección de colector de fondos.
        require(_address != address(0), "Invalid funds collector"); // La dirección no puede ser la dirección cero (address(0))
        fundsCollector = _address; // Dirección proporcionada a la variable fundsCollector.
    }

// Dirección para colectar las tarifas de transacción.
    function setFeesCollector(address _address) external onlyOwner { // Parámetro, dirección del colector de tarifas.
        require(_address != address(0), "Invalid fees collector"); // La dirección no puede ser la dirección cero (address(0))
        feesCollector = _address; // Dirección proporcionada a la variable feesCollector.
    }

// Porcentaje de beneficio a pagar en las reclamaciones.
    function setProfitToPay(uint32 _profitToPay) external onlyOwner { // Parámetro, porcentaje de beneficio a pagar.
        profitToPay = _profitToPay; // Valor proporcionado a la variable profitToPay.
    }

// Función que Habilita o deshabilita la compra de NFTs.
    function setCanBuy(bool _canBuy) external onlyOwner { // Parámetro, booleano que indica si la compra está permitida.
        canBuy = _canBuy;  // Valor proporcionado a la variable canBuy.
    }

// Función que Habilita o deshabilita la reclamación de NFTs.
    function setCanClaim(bool _canClaim) external onlyOwner { // Parámetro, booleano que indica si la reclamacion está permitida.
        canClaim = _canClaim; // Valor proporcionado a la variable canClaim.
    }

// Función que Habilita o deshabilita el intercambio de NFTs.
    function setCanTrade(bool _canTrade) external onlyOwner { // Parámetro, booleano que indica si la intercambio está permitido.
        canTrade = _canTrade; // Valor proporcionado a la variable canTrade.
    }

// Valor máximo que se puede recaudar de venta de NFTs.
    function setMaxValueToRaise(uint256 _maxValueToRaise) external onlyOwner { // Parámetro, valor máximo a recaudar.
        maxValueToRaise = _maxValueToRaise; // Valor proporcionado a la variable maxValueToRaise.
    }
    
// Función para agregar un valor válido para NFTs.   
    function addValidValues(uint256 value) external onlyOwner { // Parámetro, valor que se quiere agregar como válido.
        validValues[value] = true; // Valor como válido en el mapeo validValues.
    }

// Función para establecer la cantidad máxima de NFTs por operación.
    function setMaxBatchCount(uint16 _maxBatchCount) external onlyOwner { // Parámetro, cantidad máxima de NFTs por operación.
        maxBatchCount = _maxBatchCount; // Valor proporcionado a la variable maxBatchCount.
    }

// Tarifa aplicada a las compras de NFTs.
    function setBuyFee(uint16 _buyFee) external onlyOwner { // Parámetro, porcentaje de tarifa para compras.
        buyFee = _buyFee; // Valor proporcionado a la variable buyFee.
    }

// Tarifa aplicada a las transacciones de NFTs.
    function setTradeFee(uint16 _tradeFee) external onlyOwner { // Parámetro, porcentaje de tarifa para transacciones.
        tradeFee = _tradeFee; // Valor proporcionado a la variable tradeFee.
    }


    //* =======================
    //*         ARRAYS
    //* =======================

// Verificar duplicados en el array antes de agregar un nuevo valor.
    function addToArray(uint256 tokenId) private { // Parámetro, array de enteros donde se añadirá el valor y valor que se añadirá al array.

// Posición del value en el array list usando la función find.
        uint256 index = find(tokenId);
        if (index == listTokensOnSale.length) {
            listTokensOnSale.push(tokenId);
        }
    }

// Eliminar un valor del array.
    function removeFromArray(uint256 tokenId) private { // Parámetros, array de enteros del cual se eliminará el valor y valor que se eliminara al array.
// Posición del value en el array list usando la función find.
        uint256 index = find(tokenId);
        uint256 length = listTokensOnSale.length;
        if (index < length) { // Si el valor está en el array, reemplazar el valor con el último valor en el array y despues reducir el tamaño del array.
            listTokensOnSale[index] = listTokensOnSale[length - 1];
            // Reducir el tamaño del array
            listTokensOnSale.pop();
        }
    }

// Buscar un valor en un array y retornar su índice o la longitud del array si no se encuentra.
    function find(uint256 tokenId) private view returns(uint256)  { // Parámetros, array de enteros en el cual se buscará el valor y valor que se buscará en el array..
        for (uint256 i = 0; i < listTokensOnSale.length; i++) {
            if (listTokensOnSale[i] == tokenId) {
                return i;
            }
        }
        return listTokensOnSale.length; // Si no se encuentra, retornar la longitud del array.
    }


    //* =======================
    //* NOT SUPPORTED FUNCTIONS
    //* =======================

// Funciones para deshabilitar las transferencias de NFTs,

    function transferFrom(address, address, uint256) 
        public 
        pure
        override(ERC721, IERC721) 
    {
        revert("Not Allowed");
    }

    function safeTransferFrom(address, address, uint256) 
        public pure override(ERC721, IERC721) 
    {
        revert("Not Allowed");
    }

    function safeTransferFrom(address, address, uint256,  bytes memory) 
        public 
        pure
        override(ERC721, IERC721) 
    {
        revert("Not Allowed");
    }


    // Compliance required by Solidity

// Funciones para asegurar que el contrato cumple con los estándares requeridos por ERC721 y ERC721Enumerable.

    function _beforeTokenTransfer(address from, address to, uint256 tokenId)
        internal 
        override(ERC721Enumerable)
    {
        super._beforeTokenTransfer(from, to, tokenId);
    }
   
}


// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Test.sol";
import "../src/ABIEncoder.sol"; // Ajusta la ruta a tu contrato

contract AprendeABITest is Test {
    AprendeABI_DEX dex;
    
    // Creamos un usuario ficticio con su llave privada
    uint256 internal constant TRADER_PK = 0xA11CE; // Llave privada de "Alice"
    address internal trader = vm.addr(TRADER_PK);

    function setUp() public {
        dex = new AprendeABI_DEX();
    }

    function test_EjecutarOrdenConFirmaReal() public {
        // 1. Definimos los datos de la orden
        uint256 cantidad = 100;
        uint256 precio = 5;

        // 2. EMPAQUETADO (abi.encode)
        // Esto es lo que viajará como "payload"
        bytes memory datosOrden = abi.encode(trader, cantidad, precio);

        // 3. HASHING (keccak256)
        // Creamos la "huella digital" que se va a firmar
        bytes32 hashOrden = keccak256(datosOrden);

        // 4. FIRMA (Criptografía)
        // Usamos la utilidad de Foundry 'vm.sign' para firmar el hash
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(TRADER_PK, hashOrden);
        
        // Empaquetamos v, r, s en un solo chorizo de 65 bytes (formato estándar)
        bytes memory firmaReal = abi.encodePacked(r, s, v);

        // 5. EJECUCIÓN
        // Llamamos al contrato enviando los bytes y la firma
        dex.ejecutarOrdenFirmada(datosOrden, firmaReal);

        // 6. VERIFICACIÓN
        // Comprobamos que el contrato marcó la orden como ejecutada
        assertTrue(dex.ordenesEjecutadas(hashOrden));
    }

    function test_RevertirSiLosDatosSonManipulados() public {
        uint256 cantidad = 100;
        uint256 precio = 5;

        bytes memory datosOriginales = abi.encode(trader, cantidad, precio);
        bytes32 hashOriginal = keccak256(datosOriginales);
        
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(TRADER_PK, hashOriginal);
        bytes memory firma = abi.encodePacked(r, s, v);

        // --- EL ATAQUE ---
        // Alguien intenta ejecutar la orden pero cambia el PRECIO a 10
        bytes memory datosManipulados = abi.encode(trader, cantidad, 10);

        // El contrato debe detectar que la firma no corresponde a estos nuevos datos
        vm.expectRevert("Firma no coincide con el trader");
        dex.ejecutarOrdenFirmada(datosManipulados, firma);
    }
}

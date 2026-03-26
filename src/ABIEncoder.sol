// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract AprendeABI_DEX {
    mapping(bytes32 => bool) public ordenesEjecutadas;

    // 1. CASO: abi.encode + keccak256 (Identificación)
    // Generamos un ID único para una orden de compra
    function generarIdOrden(address trader, uint256 cantidad, uint256 precio) public pure returns (bytes32) {
        // Empaquetamos los datos y les sacamos la "huella dactilar"
        return keccak256(abi.encode(trader, cantidad, precio));
    }

    // 2. CASO: abi.decode + ecrecover (Seguridad/Firma)
    // Ejecuta una orden que el usuario firmó "fuera de la cadena"
    function ejecutarOrdenFirmada(bytes memory datosOrden, bytes memory firma) public {
        // A. Recuperamos los datos originales (Desempaquetar)
        (address trader, uint256 cantidad, uint256 precio) = abi.decode(datosOrden, (address, uint256, uint256));

        // B. Re-calculamos el Hash para verificar la firma
        bytes32 hashOrden = keccak256(datosOrden);
        
        // C. Troceamos la firma (v, r, s) para validar
        (uint8 v, bytes32 r, bytes32 s) = separarFirma(firma);
        address firmante = ecrecover(hashOrden, v, r, s);

        require(firmante == trader, "Firma no coincide con el trader");
        require(!ordenesEjecutadas[hashOrden], "Orden ya fue usada");

        ordenesEjecutadas[hashOrden] = true;
    }

    // 3. CASO: abi.encodeWithSignature + .call (Interacción externa)
    // Simulamos llamar a otro contrato (ej. Uniswap) sin tener su interfaz
    function llamarContratoExterno(address contrato, uint256 valor) public returns (bool) {
        // Creamos el "payload" para una función imaginaria 'depositar(uint256)'
        bytes memory payload = abi.encodeWithSignature("depositar(uint256)", valor);
        
        // Ejecutamos la llamada de bajo nivel
        (bool exito, ) = contrato.call(payload);
        return exito;
    }

    // Función auxiliar para trocear la firma (v, r, s)
    function separarFirma(bytes memory sig) internal pure returns (uint8 v, bytes32 r, bytes32 s) {
        require(sig.length == 65, "Firma invalida");
        assembly {
            r := mload(add(sig, 32))
            s := mload(add(sig, 64))
            v := byte(0, mload(add(sig, 96)))
        }
    }
}

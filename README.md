# kipu_bank-sol
SC con la función de depósitos y retiros de tokens, en una bóveda personal.
 KipuBank
Un contrato inteligente bancario simple implementado en Solidity que permite a los usuarios depositar y retirar ETH de forma segura con límites configurables.
Descripción
KipuBank es un contrato inteligente que proporciona bóvedas personales para cada usuario donde pueden:

Depositar ETH de forma segura
Retirar fondos con límites por transacción
Consultar su balance y estadísticas del banco

Solidity ^0.8.20
Remix IDE / Hardhat / Foundry (para despliegue)

 Instalación
Opción 1: Usar Remix IDE (Recomendado para principiantes)

Ve a Remix IDE
Crea un nuevo archivo llamado KipuBank.sol
Copia y pega el código del contrato
Compila con Solidity 0.8.20 o superior

Compilar el contrato:

Ve a la pestaña "Solidity Compiler" (ícono de S)
Selecciona versión 0.8.20 o superior
Click en "Compile KipuBank.sol"


Desplegar el contrato:

Ve a la pestaña "Deploy & Run Transactions" (ícono de Ethereum)
Selecciona el ambiente:

Remix VM (London) para pruebas locales
Injected Provider - MetaMask para redes reales


En el campo del constructor, ingresa los parámetros:



     WITHDRAWALTHRESHOLD: 1000000000000000000  (1 ETH en wei)
     BANKCAP: 100000000000000000000            (100 ETH en wei)

Click en "Deploy"


Verificar el despliegue:

Verás el contrato desplegado en "Deployed Contracts"
Copia la dirección del contrato para futuras interacciones

 Cómo Interactuar con el Contrato
1. Depositar ETH
En Remix:

Ingresa la cantidad en el campo "VALUE" (ejemplo: 0.5 Ether)
Click en el botón naranja deposit

Desde código (ethers.js):
javascriptconst tx = await kipuBank.deposit({ value: ethers.parseEther("0.5") });
await tx.wait();
console.log("Depósito exitoso!");
Con Web3.js:
javascriptawait kipuBank.methods.deposit().send({
  from: userAddress,
  value: web3.utils.toWei("0.5", "ether")
});
2. Retirar ETH
En Remix:

Ingresa la cantidad en wei en el campo amount (ejemplo: 500000000000000000 para 0.5 ETH)
Click en el botón naranja withdraw

Desde código (ethers.js):
javascriptconst tx = await kipuBank.withdraw(ethers.parseEther("0.5"));
await tx.wait();
console.log("Retiro exitoso!");
3. Consultar Balance
En Remix:

Click en el botón azul getMyVaultBalance para ver tu balance
O usa getVaultBalance con una dirección específica

Desde código:
javascriptconst balance = await kipuBank.getMyVaultBalance();
console.log("Mi balance:", ethers.formatEther(balance), "ETH");
4. Ver Estadísticas del Banco
javascript// Total de depósitos en el banco
const totalDeposits = await kipuBank.getTotalDeposits();

// Número de depósitos realizados
const depositCount = await kipubank.getDepositCount();

// Número de retiros realizados
const withdrawalCount = await kipuBank.getWithdrawalCount();

// Capacidad disponible antes de alcanzar el límite
const availableCapacity = await kipuBank.getAvailableCapacity();

Errores Personalizados
El contrato puede revertir con los siguientes errores:

KipuBank__DepositAmountMustBeGreaterThanZero: Intentaste depositar 0 ETH
KipuBank__DepositExceedsBankCap: El depósito excede el límite del banco
KipuBank__WithdrawalAmountMustBeGreaterThanZero: Intentaste retirar 0 ETH
KipuBank__InsufficientBalance: No tienes suficiente balance
KipuBank__WithdrawalExceedsThreshold: El retiro excede el límite por transacción
KipuBank__TransferFailed: Falló la transferencia de ETH

Eventos
El contrato emite los siguientes eventos:
solidityevent Deposit(address indexed user, uint256 amount, uint256 newBalance);
event Withdrawal(address indexed user, uint256 amount, uint256 remainingBalance);
Puedes escuchar estos eventos para actualizar tu interfaz en tiempo real.

 Seguridad
El contrato implementa las siguientes medidas de seguridad:

 Patrón Checks-Effects-Interactions para prevenir reentrancia
Uso de call en lugar de transfer para transferencias seguras
 Errores personalizados para claridad
 Modificadores para validación
 Variables inmutables para gas optimization
 Convenciones de nombres claras

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title KipuBank
 * @author Tu Nombre
 * @notice Contrato bancario simple que permite depósitos y retiros de ETH con límites configurables
 * @dev Implementa bóvedas personales para cada usuario con límites de retiro y depósito global
 */
contract KipuBank {
    /*  ERRORES PERSONALIZADOS*/

    /// @notice Error lanzado cuando el monto del depósito es cero
    error KipuBank__DepositAmountMustBeGreaterThanZero();

    /// @notice Error lanzado cuando el depósito excede el límite global del banco
    error KipuBank__DepositExceedsBankCap();

    /// @notice Error lanzado cuando el monto de retiro es cero
    error KipuBank__WithdrawalAmountMustBeGreaterThanZero();

    /// @notice Error lanzado cuando el usuario intenta retirar más de lo que tiene
    error KipuBank__InsufficientBalance();

    /// @notice Error lanzado cuando el retiro excede el umbral máximo permitido
    error KipuBank__WithdrawalExceedsThreshold();

    /// @notice Error lanzado cuando falla la transferencia de ETH
    error KipuBank__TransferFailed();

    /*  VARIABLES DE ESTADO*/

    /// @notice Umbral máximo de retiro por transacción (en wei)
    /// @dev Inmutable, se establece en el constructor
    uint256 public immutable i_withdrawalThreshold;

    /// @notice Límite global de depósitos que puede contener el banco (en wei)
    /// @dev Se establece en el constructor
    uint256 public immutable i_bankCap;

    /// @notice Balance total depositado en el banco
    uint256 private s_totalDeposits;

    /// @notice Contador total de depósitos realizados
    uint256 private s_depositCount;

    /// @notice Contador total de retiros realizados
    uint256 private s_withdrawalCount;

    /// @notice Mapeo de dirección de usuario a su balance en la bóveda
    mapping(address => uint256) private s_vaults;

    /* EVENTOS*/

    /// @notice Evento emitido cuando un usuario deposita ETH
    /// @param user Dirección del usuario que deposita
    /// @param amount Cantidad depositada en wei
    /// @param newBalance Nuevo balance del usuario en su bóveda
    event Deposit(address  user, uint256 amount, uint256 newBalance);

    /// @notice Evento emitido cuando un usuario retira ETH
    /// @param user Dirección del usuario que retira
    /// @param amount Cantidad retirada en wei
    /// @param remainingBalance Balance restante del usuario en su bóveda
    event Withdrawal(address  user, uint256 amount, uint256 remainingBalance);

    /*    MODIFICADORES*/

    /// @notice Verifica que el monto sea mayor que cero
    /// @param amount Monto a verificar
    modifier nonZeroAmount(uint256 amount) {
        if (amount == 0) {
            revert KipuBank__DepositAmountMustBeGreaterThanZero();
        }
        _;
    }

    /// @notice Verifica que el usuario tenga suficiente balance
    /// @param amount Monto a verificar
    modifier hasSufficientBalance(uint256 amount) {
        if (s_vaults[msg.sender] < amount) {
            revert KipuBank__InsufficientBalance();
        }
        _;
    }

    /*CONSTRUCTOR*/

    /**
     * @notice Inicializa el contrato KipuBank con parámetros de límites
     * @param withdrawalThreshold Límite máximo de retiro por transacción (en wei)
     * @param bankCap Límite global de depósitos del banco (en wei)
     */
    constructor(uint256 withdrawalThreshold, uint256 bankCap) {
        i_withdrawalThreshold = withdrawalThreshold;
        i_bankCap = bankCap;
    }

    /*  FUNCIONES EXTERNAS/*/

    /**
     * @notice Permite a un usuario depositar ETH en su bóveda personal
     * @dev Verifica que el depósito no exceda el bankCap y actualiza el estado antes de la interacción
     */
    function deposit() external payable nonZeroAmount(msg.value) {
        // Checks: Verificar que no se exceda el límite del banco
        if (s_totalDeposits + msg.value > i_bankCap) {
            revert KipuBank__DepositExceedsBankCap();
        }

        // Effects: Actualizar el estado
        s_vaults[msg.sender] += msg.value;
        s_totalDeposits += msg.value;
        s_depositCount++;

        // Interactions: Emitir evento
        emit Deposit(msg.sender, msg.value, s_vaults[msg.sender]);
    }

    /**
     * @notice Permite a un usuario retirar ETH de su bóveda personal
     * @dev Verifica balance suficiente y límite de retiro, aplica patrón checks-effects-interactions
     * @param amount Cantidad a retirar en wei
     */
    function withdraw(uint256 amount)
        external
        nonZeroAmount(amount)
        hasSufficientBalance(amount)
    {
        // Checks: Verificar que no se exceda el umbral de retiro
        if (amount > i_withdrawalThreshold) {
            revert KipuBank__WithdrawalExceedsThreshold();
        }

        // Effects: Actualizar el estado ANTES de la transferencia
        s_vaults[msg.sender] -= amount;
        s_totalDeposits -= amount;
        s_withdrawalCount++;

        // Guardar balance para el evento
        uint256 remainingBalance = s_vaults[msg.sender];

        // Interactions: Transferir ETH al usuario
        _transferETH(msg.sender, amount);

        // Emitir evento
        emit Withdrawal(msg.sender, amount, remainingBalance);
    }

    /*  FUNCIONES DE VISTA*/

    /**
     * @notice Obtiene el balance de la bóveda de un usuario
     * @param user Dirección del usuario
     * @return Balance en wei del usuario
     */
    function getVaultBalance(address user) external view returns (uint256) {
        return s_vaults[user];
    }

    /**
     * @notice Obtiene el balance de la bóveda del llamador
     * @return Balance en wei del usuario actual
     */
    function getMyVaultBalance() external view returns (uint256) {
        return s_vaults[msg.sender];
    }

    /**
     * @notice Obtiene el total de depósitos en el banco
     * @return Total de depósitos en wei
     */
    function getTotalDeposits() external view returns (uint256) {
        return s_totalDeposits;
    }

    /**
     * @notice Obtiene el número total de depósitos realizados
     * @return Contador de depósitos
     */
    function getDepositCount() external view returns (uint256) {
        return s_depositCount;
    }

    /**
     * @notice Obtiene el número total de retiros realizados
     * @return Contador de retiros
     */
    function getWithdrawalCount() external view returns (uint256) {
        return s_withdrawalCount;
    }

    /**
     * @notice Obtiene el balance disponible antes de alcanzar el bankCap
     * @return Espacio disponible en wei
     */
    function getAvailableCapacity() external view returns (uint256) {
        return i_bankCap - s_totalDeposits;
    }

    /*   FUNCIONES PRIVADAS/*/

    /**
     * @notice Transfiere ETH de forma segura a una dirección
     * @dev Usa call de bajo nivel y verifica el éxito de la transacción
     * @param to Dirección destino
     * @param amount Cantidad a transferir en wei
     */
    function _transferETH(address to, uint256 amount) private {
        (bool success, ) = payable(to).call{value: amount}("");
        if (!success) {
            revert KipuBank__TransferFailed();
        }
    }

"Add KipuBank smart contract"
}

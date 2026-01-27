Address=0xE49ecc2a5726119740a40a1AF0B2501B9D83ea4f

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

contract ERC6551Registry {
    /// @notice Emitted when a minimal-proxy account is deployed
    event AccountCreated(
        address indexed proxy,
        address implementation,
        uint256 chainId,
        address tokenContract,
        uint256 tokenId,
        uint256 salt
    );

    /**
     * @notice Deploys a minimal proxy for a token-bound account via CREATE2,
     *         then optionally calls its initData.
     * @param implementation The address of the ERC-6551 account implementation.
     * @param chainId The chain ID to embed in the proxy bytecode.
     * @param tokenContract The ERC-721 contract address this account is bound to.
     * @param tokenId The token ID this account is bound to.
     * @param saltInput A user-provided salt to further randomize the address.
     * @param initData Optional initialization call data for the new proxy.
     * @return proxy The address of the deployed minimal-proxy.
     */
    function createAccount(
        address implementation,
        uint256 chainId,
        address tokenContract,
        uint256 tokenId,
        uint256 saltInput,
        bytes calldata initData
    ) external payable returns (address proxy) {
        // 1) Derive a unique CREATE2 salt
        bytes32 salt = keccak256(
            abi.encodePacked(chainId, tokenContract, tokenId, saltInput)
        );

        // 2) Build the minimal-proxy creation code in memory
        bytes memory bytecode = abi.encodePacked(
            hex"603a600e3d39601a805130553df3363d3d373d3d3d363d73",
            implementation,
            hex"5af43d82803e903d91602b57fd5bf3"
        );

        // 3) Compute the proxy address (CREATE2)
        proxy = address(
            uint160(
                uint256(
                    keccak256(
                        abi.encodePacked(
                            bytes1(0xff),
                            address(this),
                            salt,
                            keccak256(bytecode)
                        )
                    )
                )
            )
        );

        // 4) Deploy via CREATE2 if not already deployed
        if (proxy.code.length == 0) {
            assembly {
                let deployed := create2(
                    callvalue(),           // forward any ETH sent
                    add(bytecode, 0x20),   // start of bytecode
                    mload(bytecode),       // length of bytecode
                    salt                   // salt for deterministic address
                )
                if iszero(deployed) {
                    revert(0, 0)
                }
                proxy := deployed
            }
        }

        emit AccountCreated(
            proxy,
            implementation,
            chainId,
            tokenContract,
            tokenId,
            saltInput
        );

        // 5) Execute initData on the proxy, if provided
        if (initData.length > 0) {
            (bool success, ) = proxy.call(initData);
            require(success, "init failed");
        }
    }

    /**
     * @notice Predicts the address of a token-bound account using the same CREATE2 logic.
     */
    function account(
        address implementation,
        uint256 chainId,
        address tokenContract,
        uint256 tokenId,
        uint256 saltInput
    ) external view returns (address) {
        bytes32 salt = keccak256(
            abi.encodePacked(chainId, tokenContract, tokenId, saltInput)
        );
        bytes memory bytecode = abi.encodePacked(
            hex"603a600e3d39601a805130553df3363d3d373d3d3d363d73",
            implementation,
            hex"5af43d82803e903d91602b57fd5bf3"
        );
        bytes32 hash = keccak256(
            abi.encodePacked(
                bytes1(0xff),
                address(this),
                salt,
                keccak256(bytecode)
            )
        );
        return address(uint160(uint256(hash)));
    }
}

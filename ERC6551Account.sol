Address: 0x84A4e7469Ad050C6A2EA3099f383C5cFAC80d2FB

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/utils/introspection/IERC165.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/interfaces/IERC1271.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/utils/cryptography/SignatureChecker.sol";
import "@openzeppelin/contracts/token/ERC1155/IERC1155Receiver.sol"; // Import ERC1155Receiver
// Consider pinning these dependencies locally for production stability.
import "https://github.com/net2devcrypto/ERC-6551-NFT-Wallets-Web3-Front-End-NextJS/blob/main/imports/IERC6551.sol"; 
import "https://github.com/net2devcrypto/ERC-6551-NFT-Wallets-Web3-Front-End-NextJS/blob/main/imports/ERC6551Bytecode.sol";

contract ERC6551Account is IERC165, IERC1271, IERC6551Account, IERC1155Receiver {
    using SafeERC20 for IERC20;

    // Execute a generic call from this TBA
    function executeCall(address to, uint256 value, bytes calldata data) external payable returns (bytes memory result) {
        require(msg.sender == owner(), "Not token owner");
        bool success;
        (success, result) = to.call{value: value}(data);
        if (!success) {
            assembly {
                revert(add(result, 32), mload(result))
            }
        }
    }

    // Transfer native ETH from this account
    function send(address payable to, uint256 amount) external payable {
        require(msg.sender == owner(), "Not token owner");
        require(address(this).balance >= amount, "Insufficient funds");
        to.transfer(amount);
    }

    // Transfer ERC20 tokens using SafeERC20 to ensure safe transfers
    function sendCustom(address to, uint256 amount, IERC20 erc20contract) external {
        require(msg.sender == owner(), "Not token owner");
        uint256 balance = erc20contract.balanceOf(address(this));
        require(balance >= amount, "Insufficient funds");
        erc20contract.safeTransfer(to, amount);
    }

    // Retrieve embedded NFT information (chainId, token contract, tokenId)
    function nftInfo() external view returns (uint256 chainId, address tokenContract, uint256 tokenId) {
        uint256 length = address(this).code.length;
        return abi.decode(Bytecode.codeAt(address(this), length - 0x60, length), (uint256, address, uint256));
    }

    // Determine the owner based on the NFT associated with this TBA
    function owner() public view returns (address) {
        (uint256 chainId, address tokenContract, uint256 tokenId) = this.nftInfo();
        if (chainId != block.chainid) return address(0);
        return IERC721(tokenContract).ownerOf(tokenId);
    }

    // Declare support for interfaces
    function supportsInterface(bytes4 interfaceId) public pure override returns (bool) {
        return (interfaceId == type(IERC165).interfaceId ||
                interfaceId == type(IERC6551Account).interfaceId ||
                interfaceId == type(IERC1155Receiver).interfaceId);
    }

    // Validate a signature as per ERC‑1271. Returns the standard selector on success,
    // or 0x00000000 on failure.
    function isValidSignature(bytes32 hash, bytes memory signature) external view returns (bytes4) {
        bool isValid = SignatureChecker.isValidSignatureNow(owner(), hash, signature);
        if (isValid) {
            return IERC1271.isValidSignature.selector;
        }
        return 0x00000000;
    }

    // Return a nonce value. Currently fixed to 0 but can be extended to support meta-transactions.
    function nonce() external pure override returns (uint256) {
        return 0;
    }

    // Implement ERC1155Receiver functions:
    function onERC1155Received(
        address operator,
        address from,
        uint256 id,
        uint256 value,
        bytes calldata data
    ) external pure override returns (bytes4) {
        return this.onERC1155Received.selector;
    }

    function onERC1155BatchReceived(
        address operator,
        address from,
        uint256[] calldata ids,
        uint256[] calldata values,
        bytes calldata data
    ) external pure override returns (bytes4) {
        return this.onERC1155BatchReceived.selector;
    }

    // Allow the contract to receive ETH.
    receive() external payable {}
}

TestAddress:0x60A228829B91dD6F0d478815742FC13199C6d04a

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/* ─────────────────────────────────────────────
   OpenZeppelin 4.9.3 imports (version-pinned)
   ──────────────────────────────────────────── */
import "@openzeppelin/contracts@4.9.3/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts@4.9.3/access/Ownable.sol";

/* ─────────────────────────────────────────────
   Minimal EIP-4907 interface (12 lines)
   ──────────────────────────────────────────── */
interface IERC4907 {
    event UpdateUser(uint256 indexed tokenId, address indexed user, uint64 expires);
    function setUser(uint256 tokenId, address user, uint64 expires) external;
    function userOf(uint256 tokenId) external view returns (address);
    function userExpires(uint256 tokenId) external view returns (uint256);
}

/* ─────────────────────────────────────────────
   NerdieHome – 200 unique apartments / houses
   ──────────────────────────────────────────── */
contract NerdieHome is ERC721URIStorage, Ownable, IERC4907 {
    /* --------- config --------- */
    uint8   public constant MAX_NEIGHBOURHOODS = 5;
    uint256 public constant MAX_SUPPLY        = 200;
    mapping(uint8 => uint256) public mintPrice;
    uint256 public totalSupply;

    /* --------- metadata -------- */
    struct HomeInfo {
        uint8  neighbourhood;
        string street;
        uint16 number;
        uint8  floor;
        bool   hasGarage;
    }
    mapping(uint256 => HomeInfo) public homeData;

    /* --------- rentals --------- */
    mapping(uint256 => address) private _users;
    mapping(uint256 => uint64)  private _expires;

    constructor() ERC721("Nerdie City Home", "NCH") {
        mintPrice[0] = 0.03 ether;  // Downtown
        mintPrice[1] = 0.025 ether; // Wharf
        mintPrice[2] = 0.020 ether; // Midtown
        mintPrice[3] = 0.018 ether; // Industrial
        mintPrice[4] = 0.022 ether; // Uptown / HQ
    }

    /* --------- mint --------- */
    event HomeMinted(address indexed to, uint256 indexed id);

    function mintHome(
        uint8   nb,
        string  calldata street,
        uint16  number,
        uint8   floor,
        bool    garage,
        string  calldata tokenURI_
    ) external payable {
        require(nb < MAX_NEIGHBOURHOODS,  "Bad neighbourhood");
        require(totalSupply < MAX_SUPPLY, "Sold out");
        require(balanceOf(msg.sender) == 0, "One home per wallet");
        require(msg.value == mintPrice[nb], "Wrong ETH");

        uint256 id = ++totalSupply;
        _safeMint(msg.sender, id);
        _setTokenURI(id, tokenURI_);
        homeData[id] = HomeInfo(nb, street, number, floor, garage);

        emit HomeMinted(msg.sender, id);
    }

    /* --------- ERC-4907 rentals -------- */
    function setUser(uint256 tokenId, address user, uint64 expires) external override {
        require(_isApprovedOrOwner(msg.sender, tokenId), "Not owner/approved");
        _users[tokenId]   = user;
        _expires[tokenId] = expires;
        emit UpdateUser(tokenId, user, expires);
    }
    function userOf(uint256 tokenId) external view override returns (address) {
        return _expires[tokenId] >= block.timestamp ? _users[tokenId] : address(0);
    }
    function userExpires(uint256 tokenId) external view override returns (uint256) {
        return _expires[tokenId];
    }

    /* --------- interface support -------- */
    function supportsInterface(bytes4 iid)
        public
        view
        virtual
        override(ERC721URIStorage)
        returns (bool)
    {
        return iid == type(IERC4907).interfaceId || super.supportsInterface(iid);
    }

    /* --------- treasury withdraw -------- */
    function withdraw() external onlyOwner {
        (bool ok, ) = owner().call{value: address(this).balance}("");
        require(ok, "Withdraw failed");
    }
}

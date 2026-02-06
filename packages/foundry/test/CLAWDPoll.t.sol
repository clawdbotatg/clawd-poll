// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDPoll.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDPollTest is Test {
    CLAWDPoll public poll;
    MockCLAWD public clawd;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;

    function setUp() public {
        clawd = new MockCLAWD();
        poll = new CLAWDPoll(address(clawd));
        clawd.transfer(alice, 1e24);
        clawd.transfer(bob, 1e24);
        vm.prank(alice); clawd.approve(address(poll), type(uint256).max);
        vm.prank(bob); clawd.approve(address(poll), type(uint256).max);
    }

    function _opts() internal pure returns (string[] memory) {
        string[] memory o = new string[](3);
        o[0] = "Yes"; o[1] = "No"; o[2] = "Maybe";
        return o;
    }

    function test_CreatePoll() public {
        vm.prank(alice); uint256 id = poll.createPoll("Best option?", _opts(), 1 days);
        assertEq(id, 0);
        (string memory q, string[] memory opts,,) = poll.getPoll(0);
        assertEq(q, "Best option?"); assertEq(opts.length, 3);
    }

    function test_Vote() public {
        vm.prank(alice); poll.createPoll("Q?", _opts(), 1 days);
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice); poll.vote(0, 0);
        assertEq(clawd.balanceOf(DEAD), deadBefore + 100 * 1e18);
        (,,uint256[] memory votes,) = poll.getPoll(0);
        assertEq(votes[0], 1);
    }

    function test_MultipleVoters() public {
        vm.prank(alice); poll.createPoll("Q?", _opts(), 1 days);
        vm.prank(alice); poll.vote(0, 1);
        vm.prank(bob); poll.vote(0, 2);
        assertEq(poll.totalVotes(), 2);
    }

    function test_RevertDoubleVote() public {
        vm.prank(alice); poll.createPoll("Q?", _opts(), 1 days);
        vm.prank(alice); poll.vote(0, 0);
        vm.prank(alice);
        vm.expectRevert(bytes("Already voted"));
        poll.vote(0, 1);
    }

    function test_RevertAfterEnd() public {
        vm.prank(alice); poll.createPoll("Q?", _opts(), 1 hours);
        vm.warp(block.timestamp + 2 hours);
        vm.prank(alice);
        vm.expectRevert(bytes("Poll ended"));
        poll.vote(0, 0);
    }

    function test_RevertInvalidOption() public {
        vm.prank(alice); poll.createPoll("Q?", _opts(), 1 days);
        vm.prank(alice);
        vm.expectRevert(bytes("Invalid option"));
        poll.vote(0, 5);
    }
}

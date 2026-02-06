// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/**
 * @title CLAWDPoll
 * @notice Lightweight onchain polls. 2-5 options. 100 CLAWD burned per vote.
 */
contract CLAWDPoll {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 public constant VOTE_COST = 100 * 1e18;

    uint256 public nextPollId;
    uint256 public totalBurned;
    uint256 public totalVotes;

    struct Poll {
        address creator;
        string question;
        string[] options;
        uint256[] votes;
        uint256 endTime;
    }

    mapping(uint256 => Poll) internal _polls;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    event PollCreated(uint256 indexed id, address indexed creator, string question, uint256 optionCount, uint256 endTime);
    event Voted(uint256 indexed id, address indexed voter, uint256 option);

    constructor(address _clawd) {
        clawd = IERC20(_clawd);
    }

    function createPoll(string calldata question, string[] calldata options, uint256 duration) external returns (uint256) {
        require(options.length >= 2 && options.length <= 5, "2-5 options");
        require(bytes(question).length > 0 && bytes(question).length <= 200, "Q 1-200");
        require(duration >= 1 hours && duration <= 30 days, "1h-30d");

        uint256 id = nextPollId++;
        Poll storage p = _polls[id];
        p.creator = msg.sender;
        p.question = question;
        p.endTime = block.timestamp + duration;
        p.votes = new uint256[](options.length);
        for (uint256 i = 0; i < options.length; i++) {
            p.options.push(options[i]);
        }

        emit PollCreated(id, msg.sender, question, options.length, p.endTime);
        return id;
    }

    function vote(uint256 pollId, uint256 option) external {
        Poll storage p = _polls[pollId];
        require(block.timestamp < p.endTime, "Poll ended");
        require(option < p.options.length, "Invalid option");
        require(!hasVoted[pollId][msg.sender], "Already voted");

        clawd.safeTransferFrom(msg.sender, DEAD, VOTE_COST);
        totalBurned += VOTE_COST;

        hasVoted[pollId][msg.sender] = true;
        p.votes[option]++;
        totalVotes++;

        emit Voted(pollId, msg.sender, option);
    }

    function getPoll(uint256 id) external view returns (string memory question, string[] memory options, uint256[] memory votes, uint256 endTime) {
        Poll storage p = _polls[id];
        return (p.question, p.options, p.votes, p.endTime);
    }
}

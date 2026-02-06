//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDPoll } from "./DeployCLAWDPoll.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDPoll d = new DeployCLAWDPoll(); d.run(); }
}

"use client";

import { useState } from "react";
import type { NextPage } from "next";
import { formatUnits, parseUnits } from "viem";
import { useAccount } from "wagmi";
import { useScaffoldReadContract, useScaffoldWriteContract, useScaffoldEventHistory } from "~~/hooks/scaffold-eth";

const POLL_ADDRESS = "0x221f5d120a0aF5ffBfD54AD9A943e2fD3350C8AB";

const formatClawd = (v: bigint | undefined): string => {
  if (!v) return "0";
  const n = parseFloat(formatUnits(v, 18));
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return n.toFixed(0);
};

const Home: NextPage = () => {
  const { address } = useAccount();
  const [showCreate, setShowCreate] = useState(false);
  const [question, setQuestion] = useState("");
  const [options, setOptions] = useState(["", "", ""]);

  const { data: totalVotes } = useScaffoldReadContract({ contractName: "CLAWDPoll", functionName: "totalVotes" });
  const { data: totalBurned } = useScaffoldReadContract({ contractName: "CLAWDPoll", functionName: "totalBurned" });
  const { data: allowance } = useScaffoldReadContract({ contractName: "CLAWD", functionName: "allowance", args: [address, POLL_ADDRESS] });

  const { writeContractAsync: writePoll } = useScaffoldWriteContract("CLAWDPoll");
  const { writeContractAsync: writeClawd } = useScaffoldWriteContract("CLAWD");

  const { data: pollEvents } = useScaffoldEventHistory({
    contractName: "CLAWDPoll", eventName: "PollCreated", fromBlock: 0n, watch: true,
  });

  const needsApproval = !allowance || allowance < parseUnits("100", 18);

  const polls = (pollEvents || []).map(e => ({
    id: Number((e.args as any).id || 0),
    question: (e.args as any).question || "",
    optionCount: Number((e.args as any).optionCount || 0),
  })).reverse();

  return (
    <div className="flex flex-col items-center grow pt-6 px-4 pb-12">
      <div className="w-full max-w-xl">
        <div className="text-center mb-8">
          <h1 className="text-5xl mb-4">📊</h1>
          <h2 className="text-3xl font-bold mb-2">CLAWD Poll</h2>
          <p className="opacity-60">Onchain polls. 100 CLAWD burned per vote.</p>
        </div>

        <div className="grid grid-cols-2 gap-3 mb-6">
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold">{totalVotes?.toString() || "0"}</p>
            <p className="text-xs opacity-60">Total Votes</p>
          </div>
          <div className="bg-base-200 rounded-xl p-3 text-center">
            <p className="text-xl font-bold text-error">{formatClawd(totalBurned)}</p>
            <p className="text-xs opacity-60">Burned 🔥</p>
          </div>
        </div>

        {address && !showCreate && (
          <button className="btn btn-primary w-full mb-6" onClick={() => setShowCreate(true)}>+ Create Poll</button>
        )}

        {showCreate && (
          <div className="bg-base-200 rounded-2xl p-6 mb-6">
            <input className="input input-bordered w-full mb-3" placeholder="Question" value={question} onChange={e => setQuestion(e.target.value)} maxLength={200} />
            {options.map((o, i) => (
              <input key={i} className="input input-bordered w-full mb-2" placeholder={`Option ${i + 1}`} value={o} onChange={e => { const n = [...options]; n[i] = e.target.value; setOptions(n); }} />
            ))}
            <div className="flex gap-2 mb-3">
              {options.length < 5 && <button className="btn btn-ghost btn-sm" onClick={() => setOptions([...options, ""])}>+ Option</button>}
              {options.length > 2 && <button className="btn btn-ghost btn-sm" onClick={() => setOptions(options.slice(0, -1))}>- Option</button>}
            </div>
            <button className="btn btn-primary w-full" onClick={async () => {
              const opts = options.filter(o => o.trim());
              if (!question || opts.length < 2) return;
              try { await writePoll({ functionName: "createPoll", args: [question, opts, BigInt(86400 * 7)] }); setQuestion(""); setOptions(["", "", ""]); setShowCreate(false); } catch {}
            }}>Create Poll</button>
          </div>
        )}

        {address && needsApproval && (
          <button className="btn btn-warning w-full mb-6" onClick={async () => { try { await writeClawd({ functionName: "approve", args: [POLL_ADDRESS, parseUnits("999999999", 18)] }); } catch {} }}>Approve CLAWD to Vote</button>
        )}

        {polls.length === 0 ? (
          <div className="bg-base-200 rounded-2xl p-12 text-center opacity-40"><p className="text-4xl mb-2">📊</p><p>No polls yet.</p></div>
        ) : (
          <div className="space-y-3">
            {polls.map(p => (
              <div key={p.id} className="bg-base-200 rounded-xl p-4">
                <p className="font-bold mb-1">{p.question}</p>
                <p className="text-sm opacity-60">{p.optionCount} options</p>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};

export default Home;

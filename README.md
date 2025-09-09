# 🔬 Peer-Reviewed Research DAO

A decentralized autonomous organization for scientific research funding and peer review on the Stacks blockchain.

## 🎯 Overview

The Peer-Reviewed Research DAO enables scientists to submit research papers, receive peer reviews, and secure funding through community voting. Reviewers earn reputation and token rewards for quality evaluations.

## ✨ Features

- 📄 **Paper Submission**: Scientists submit research proposals with funding requests
- 👥 **Peer Review**: Community reviews papers and provides feedback
- 🗳️ **Voting System**: Token-weighted voting for funding decisions
- 💰 **Token Rewards**: Reviewers earn tokens for quality reviews
- 🏆 **Reputation System**: Build credibility through consistent reviewing
- 💎 **Treasury Management**: Automated funding distribution

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Stacks wallet for interactions

### Installation

```bash
git clone https://github.com/your-username/Peer-Reviewed-Research-DAO
cd Peer-Reviewed-Research-DAO
clarinet check
```

## 📋 Contract Functions

### 📝 Core Functions

#### `submit-paper`
Submit a research paper for review and funding consideration.

```clarity
(submit-paper "Research Title" "content-hash" u10000)
```

#### `review-paper`
Review a submitted paper (score 1-10, feedback optional).

```clarity
(review-paper u1 u8 "Excellent methodology and clear results")
```

#### `vote-paper`
Vote on a paper using your tokens (true = for, false = against).

```clarity
(vote-paper u1 true u1000)
```

#### `finalize-paper`
Finalize voting results and distribute funding if approved.

```clarity
(finalize-paper u1)
```

### 🔍 Read-Only Functions

- `get-paper` - Get paper details by ID
- `get-review` - Get review details for a paper
- `get-balance-of` - Check token balance
- `get-reputation` - Check reviewer reputation
- `get-vote` - Check vote details
- `get-total-supply` - Get total token supply
- `get-dao-treasury` - Get treasury balance

## 🎮 Usage Examples

### 1. Submit a Research Paper

```clarity
(contract-call? .peer-reviewed-research-dao submit-paper 
  "AI Ethics Framework" 
  "QmXoypizjW3WknFiJnKLwHCnL72vedxjQkDDP1mXWo6uco" 
  u50000)
```

### 2. Review a Paper

```clarity
(contract-call? .peer-reviewed-research-dao review-paper 
  u1 
  u9 
  "Innovative approach with solid experimental design")
```

### 3. Vote on Funding

```clarity
(contract-call? .peer-reviewed-research-dao vote-paper 
  u1 
  true 
  u5000)
```

## 🏗️ Architecture

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Scientists    │    │   Reviewers     │    │     Voters      │
│                 │    │                 │    │                 │
│ Submit Papers   │    │ Review Papers   │    │ Vote on Papers  │
│ Request Funding │    │ Earn Reputation │    │ Stake Tokens    │
└─────────────────┘    └─────────────────┘    └─────────────────┘
        │                       │                       │
        │                       │                       │
        └───────────────────────┼───────────────────────┘
                                │
                ┌─────────────────────────────────┐
                │    Peer-Reviewed Research DAO   │
                │                                 │
                │  • Paper Management             │
                │  • Review System                │
                │  • Voting Mechanism             │
                │  • Token Distribution           │
                │  • Reputation Tracking          │
                │  • Treasury Management          │
                └─────────────────────────────────┘
```

## 💡 Token Economics

- **Initial Supply**: 1,000,000 tokens
- **Review Rewards**: 100 tokens per review
- **Reputation Bonus**: 10 reputation points per review
- **Voting Power**: 1 token = 1 vote
- **Treasury**: 100,000 tokens for research funding

## 🔄 Paper Lifecycle

1. **Submission** - Scientist submits paper with funding request
2. **Review Period** - 1008 blocks (~1 week) for peer review
3. **Voting** - Community votes on funding allocation
4. **Finalization** - Results determined by majority vote
5. **Distribution** - Funding automatically distributed if approved

## 🛡️ Security Features

- **Anti-Gaming**: Reviewers cannot review their own papers
- **One Vote Rule**: Each address can only vote once per paper
- **Balance Checks**: Sufficient token balance required for voting
- **Time Limits**: Voting closes after review deadline

## 📊 Testing

```bash
clarinet test
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Submit a pull request

## 📄 License

MIT License - see LICENSE file for details

## 🌟 Future Roadmap

- 🔗 Integration with academic databases
- 📈 Advanced reputation algorithms
- 🎯 Specialized research categories
- 🌐 Cross-chain compatibility
- 📱 Mobile application interface

---

*Built with ❤️ for the scientific community*

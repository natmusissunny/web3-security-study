# 🔍 真实世界区块链项目审计指南

## 🎯 项目目标
通过审计真实存在的区块链项目，掌握实际的安全审计技能。

## 📋 审计项目选择

### 🥇 推荐项目（新手友好）

#### 1. Uniswap V2
- **项目地址**: https://github.com/Uniswap/v2-core
- **合约地址**: [主网合约地址]
- **特点**: 
  - 代码质量高，注释详细
  - 漏洞类型丰富
  - 有大量公开的审计报告
  - 社区活跃，问题讨论多

#### 2. Compound V2
- **项目地址**: https://github.com/compound-finance/compound-protocol
- **特点**:
  - 借贷协议，业务逻辑清晰
  - 有完整的测试套件
  - 历史漏洞案例丰富

#### 3. Aave V2
- **项目地址**: https://github.com/aave/aave-v2-core
- **特点**:
  - 闪电贷功能，攻击向量多
  - 复杂的利率模型
  - 多资产管理

### 🥈 进阶项目

#### 4. SushiSwap
- **项目地址**: https://github.com/sushiswap/sushiswap
- **特点**: Uniswap 分叉，可以对比发现差异

#### 5. 0x Protocol
- **项目地址**: https://github.com/0xProject/0x-monorepo
- **特点**: 订单匹配，逻辑相对简单

## 🚀 审计流程

### 第一阶段：项目准备（1-2周）

#### 1. 项目克隆和设置
```bash
# 克隆项目
git clone https://github.com/Uniswap/v2-core.git
cd v2-core

# 安装依赖
npm install

# 运行测试
npm test
```

#### 2. 环境配置
```bash
# 配置 Foundry
forge init
forge install

# 配置 Hardhat
npx hardhat init
```

#### 3. 项目理解
- [ ] 阅读 README 和文档
- [ ] 理解业务逻辑和架构
- [ ] 运行测试套件
- [ ] 绘制合约调用图

### 第二阶段：代码审查（2-3周）

#### 1. 静态分析
```bash
# 使用 Slither
slither . --print human-summary

# 使用 Mythril
myth analyze contracts/UniswapV2Pair.sol

# 使用 Echidna
echidna-test contracts/UniswapV2Pair.sol
```

#### 2. 手动代码审查
- [ ] 权限控制检查
- [ ] 重入攻击防护
- [ ] 整数溢出检查
- [ ] 外部调用安全
- [ ] 业务逻辑分析

#### 3. 重点关注区域
```solidity
// 1. 权限控制
function setFeeTo(address _feeTo) external {
    require(msg.sender == feeToSetter, 'UniswapV2: FORBIDDEN');
    feeTo = _feeTo;
}

// 2. 重入攻击防护
function swap(uint amount0Out, uint amount1Out, address to, bytes calldata data) external lock {
    // lock 修饰符防止重入
}

// 3. 数学计算
function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut) internal pure returns (uint amountOut) {
    require(amountIn > 0, 'UniswapV2Library: INSUFFICIENT_INPUT_AMOUNT');
    require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
    uint amountInWithFee = amountIn.mul(997);
    uint numerator = amountInWithFee.mul(reserveOut);
    uint denominator = reserveIn.mul(1000).add(amountInWithFee);
    amountOut = numerator / denominator;
}
```

### 第三阶段：动态测试（2-3周）

#### 1. 单元测试
```solidity
// test/UniswapV2Pair.t.sol
contract UniswapV2PairTest is Test {
    UniswapV2Pair pair;
    
    function setUp() public {
        // 部署合约
        pair = new UniswapV2Pair();
    }
    
    function testReentrancyProtection() public {
        // 测试重入攻击防护
        vm.expectRevert();
        pair.swap(0, 0, address(this), "");
    }
    
    function testIntegerOverflow() public {
        // 测试整数溢出
        uint maxUint = type(uint).max;
        // 测试边界情况
    }
}
```

#### 2. 模糊测试
```solidity
function testFuzz_Swap(uint256 amountIn, uint256 reserveIn, uint256 reserveOut) public {
    // 限制输入范围
    vm.assume(amountIn > 0 && amountIn < 1e20);
    vm.assume(reserveIn > 0 && reserveIn < 1e20);
    vm.assume(reserveOut > 0 && reserveOut < 1e20);
    
    // 测试 swap 函数
    uint amountOut = pair.getAmountOut(amountIn, reserveIn, reserveOut);
    
    // 验证输出合理性
    assert(amountOut < reserveOut);
}
```

#### 3. 集成测试
```solidity
function testIntegration_CompleteSwap() public {
    // 1. 添加流动性
    pair.mint(address(this));
    
    // 2. 执行交换
    pair.swap(1000, 0, address(this), "");
    
    // 3. 验证状态
    // 检查余额变化
    // 检查储备金变化
}
```

### 第四阶段：漏洞挖掘（2-3周）

#### 1. 常见漏洞检查清单

**重入攻击**:
- [ ] 外部调用前是否更新状态
- [ ] 是否使用 ReentrancyGuard
- [ ] 回调函数是否安全

**整数溢出**:
- [ ] 数学运算是否安全
- [ ] 是否使用 SafeMath
- [ ] 边界条件处理

**权限控制**:
- [ ] 管理员函数是否受保护
- [ ] 角色权限是否合理
- [ ] 升级机制是否安全

**业务逻辑**:
- [ ] 经济模型是否合理
- [ ] 状态一致性检查
- [ ] 竞态条件处理

#### 2. 高级攻击向量

**闪电贷攻击**:
```solidity
// 测试闪电贷攻击
function testFlashLoanAttack() public {
    // 1. 借入大量资金
    // 2. 操纵价格
    // 3. 获利
    // 4. 还款
}
```

**预言机操纵**:
```solidity
// 测试预言机操纵
function testOracleManipulation() public {
    // 1. 操纵价格预言机
    // 2. 利用价格差异获利
}
```

### 第五阶段：报告撰写（1-2周）

#### 1. 报告结构
```markdown
# 安全审计报告

## 执行摘要
- 审计范围
- 关键发现
- 风险等级

## 详细发现
### 高危漏洞
1. [漏洞标题]
   - 描述
   - 影响
   - 修复建议

### 中危漏洞
1. [漏洞标题]

### 低危漏洞
1. [漏洞标题]

## 建议
- 短期修复
- 长期改进
- 最佳实践
```

#### 2. 提交方式
- **GitHub Issues**: 直接提交到项目仓库
- **安全邮件**: 发送到项目安全团队
- **社区讨论**: 在 Discord/Telegram 中讨论

## 🛠️ 实用工具

### 1. 代码分析工具
```bash
# 静态分析
slither . --print human-summary
myth analyze contracts/
echidna-test contracts/

# 依赖检查
npm audit
cargo audit
```

### 2. 测试工具
```bash
# 单元测试
forge test
npx hardhat test

# 覆盖率测试
forge coverage
npx hardhat coverage
```

### 3. 监控工具
```bash
# Gas 分析
forge test --gas-report
npx hardhat test --gas

# 性能分析
forge test --fuzz
```

## 📚 学习资源

### 1. 官方文档
- [Uniswap V2 文档](https://docs.uniswap.org/protocol/V2/introduction)
- [Compound 文档](https://docs.compound.finance/)
- [Aave 文档](https://docs.aave.com/)

### 2. 历史漏洞
- [DeFi 漏洞数据库](https://rekt.news/)
- [Immunefi 漏洞报告](https://immunefi.com/bug-bounty/)
- [HackenProof 漏洞报告](https://hackenproof.com/)

### 3. 社区资源
- [Ethereum Research](https://ethresear.ch/)
- [DeFi Security](https://defisafety.com/)
- [Trail of Bits 博客](https://blog.trailofbits.com/)

## 🎯 实际应用建议

### 1. 从简单开始
- 先选择逻辑相对简单的项目
- 从单个合约开始审计
- 逐步扩展到复杂协议

### 2. 建立方法论
- 制定标准化的审计流程
- 建立漏洞检查清单
- 记录每次审计的经验

### 3. 参与社区
- 加入项目的 Discord/Telegram
- 参与技术讨论
- 分享审计发现

### 4. 持续学习
- 关注新的攻击向量
- 学习新的防护技术
- 参与 CTF 比赛

## 🚀 下一步行动

### 本周目标
- [ ] 选择一个目标项目
- [ ] 克隆项目并运行测试
- [ ] 理解基本业务逻辑

### 本月目标
- [ ] 完成静态代码分析
- [ ] 编写基础测试用例
- [ ] 发现第一个漏洞

### 本季度目标
- [ ] 完成第一个项目审计
- [ ] 提交漏洞报告
- [ ] 建立审计方法论

记住：**实践是最好的老师**！通过审计真实项目，你会学到比理论多得多的知识。

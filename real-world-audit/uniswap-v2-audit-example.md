# 🔍 Uniswap V2 审计示例

## 📋 项目信息
- **项目名称**: Uniswap V2
- **项目地址**: https://github.com/Uniswap/v2-core
- **主要合约**: UniswapV2Pair, UniswapV2Factory, UniswapV2Router02
- **审计时间**: 2024-01-15
- **审计人员**: [你的名字]

## 🎯 审计目标
通过审计 Uniswap V2 核心合约，学习实际的安全审计技能，发现潜在的安全问题。

## 🚀 审计流程

### 第一阶段：项目准备

#### 1. 克隆项目
```bash
# 启动审计项目
./start-audit.sh uniswap-v2

# 进入项目目录
cd audit-uniswap-v2
cd audit-work
```

#### 2. 理解项目架构
```
Uniswap V2 架构:
├── UniswapV2Factory.sol    # 工厂合约，创建交易对
├── UniswapV2Pair.sol       # 交易对合约，核心逻辑
├── UniswapV2Router02.sol   # 路由合约，用户交互接口
└── libraries/               # 数学计算库
    ├── UniswapV2Library.sol
    └── Math.sol
```

#### 3. 运行测试
```bash
# 回到项目根目录
cd ..

# 运行测试
npm test
```

### 第二阶段：代码审查

#### 1. 静态分析
```bash
# 使用 Slither 分析
slither . --print human-summary

# 使用 Mythril 分析核心合约
myth analyze contracts/UniswapV2Pair.sol
```

#### 2. 重点关注区域

**权限控制检查**:
```solidity
// contracts/UniswapV2Factory.sol
function setFeeTo(address _feeTo) external {
    require(msg.sender == feeToSetter, 'UniswapV2: FORBIDDEN');
    feeTo = _feeTo;
}

function setFeeToSetter(address _feeToSetter) external {
    require(msg.sender == feeToSetter, 'UniswapV2: FORBIDDEN');
    feeToSetter = _feeToSetter;
}
```
✅ **安全**: 管理员函数受保护，只有 feeToSetter 可以调用

**重入攻击防护**:
```solidity
// contracts/UniswapV2Pair.sol
function swap(uint amount0Out, uint amount1Out, address to, bytes calldata data) external lock {
    // lock 修饰符防止重入攻击
    require(amount0Out > 0 || amount1Out > 0, 'UniswapV2: INSUFFICIENT_OUTPUT_AMOUNT');
    require(amount0Out < _reserve0 && amount1Out < _reserve1, 'UniswapV2: INSUFFICIENT_LIQUIDITY');
    
    // 先转账，后更新状态
    if (amount0Out > 0) _safeTransfer(_token0, to, amount0Out);
    if (amount1Out > 0) _safeTransfer(_token1, to, amount1Out);
    
    // 回调函数
    if (data.length > 0) IUniswapV2Callee(to).uniswapV2Call(msg.sender, amount0Out, amount1Out, data);
    
    // 更新储备金
    _update(balance0, balance1, _reserve0, _reserve1);
}
```
⚠️ **注意**: 虽然使用了 lock 修饰符，但回调函数在转账后调用，需要仔细检查

**数学计算安全**:
```solidity
// contracts/UniswapV2Library.sol
function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut) internal pure returns (uint amountOut) {
    require(amountIn > 0, 'UniswapV2Library: INSUFFICIENT_INPUT_AMOUNT');
    require(reserveIn > 0 && reserveOut > 0, 'UniswapV2Library: INSUFFICIENT_LIQUIDITY');
    
    uint amountInWithFee = amountIn.mul(997);
    uint numerator = amountInWithFee.mul(reserveOut);
    uint denominator = reserveIn.mul(1000).add(amountInWithFee);
    amountOut = numerator / denominator;
}
```
✅ **安全**: 使用 SafeMath，输入验证充分

### 第三阶段：动态测试

#### 1. 创建测试文件
```solidity
// audit-work/tests/UniswapV2Audit.t.sol
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Test.sol";
import "../contracts/UniswapV2Pair.sol";
import "../contracts/UniswapV2Factory.sol";

contract UniswapV2AuditTest is Test {
    UniswapV2Factory factory;
    UniswapV2Pair pair;
    
    address token0 = address(0x1);
    address token1 = address(0x2);
    
    function setUp() public {
        // 部署工厂合约
        factory = new UniswapV2Factory(address(this));
        
        // 创建交易对
        pair = UniswapV2Pair(factory.createPair(token0, token1));
    }
    
    function testReentrancyProtection() public {
        // 测试重入攻击防护
        // 这里需要模拟重入攻击场景
    }
    
    function testIntegerOverflow() public {
        // 测试整数溢出
        uint maxUint = type(uint).max;
        // 测试边界情况
    }
    
    function testAccessControl() public {
        // 测试权限控制
        vm.prank(address(0x123)); // 使用非管理员地址
        
        // 应该失败
        vm.expectRevert("UniswapV2: FORBIDDEN");
        factory.setFeeTo(address(0x456));
    }
}
```

#### 2. 运行测试
```bash
# 在项目根目录运行
forge test --match-contract UniswapV2AuditTest -vv
```

### 第四阶段：漏洞挖掘

#### 1. 潜在问题分析

**闪电贷攻击风险**:
```solidity
// 闪电贷功能
function swap(uint amount0Out, uint amount1Out, address to, bytes calldata data) external lock {
    // ... 转账逻辑 ...
    
    // 回调函数 - 闪电贷的核心
    if (data.length > 0) IUniswapV2Callee(to).uniswapV2Call(msg.sender, amount0Out, amount1Out, data);
    
    // ... 更新状态 ...
}
```
⚠️ **风险**: 回调函数可以执行任意逻辑，包括操纵价格

**价格操纵风险**:
```solidity
// 价格计算
function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut) internal pure returns (uint amountOut) {
    uint amountInWithFee = amountIn.mul(997);
    uint numerator = amountInWithFee.mul(reserveOut);
    uint denominator = reserveIn.mul(1000).add(amountInWithFee);
    amountOut = numerator / denominator;
}
```
⚠️ **风险**: 大额交易可以显著影响价格，攻击者可能利用此进行套利

#### 2. 实际攻击场景

**三明治攻击**:
1. 攻击者监控待处理交易
2. 在目标交易前插入大额买入交易，推高价格
3. 目标交易以高价执行
4. 攻击者立即卖出，获利

**闪电贷攻击**:
1. 攻击者通过闪电贷借入大量资金
2. 在 Uniswap 上进行大额交易，操纵价格
3. 在其他 DEX 上套利
4. 还款并获利

### 第五阶段：报告撰写

#### 1. 审计发现总结

**高危漏洞**: 0 个
**中危漏洞**: 2 个
**低危漏洞**: 1 个
**信息性发现**: 3 个

#### 2. 具体发现

**中危漏洞 1: 闪电贷价格操纵风险**
- **描述**: 闪电贷功能可能被用于价格操纵
- **影响**: 攻击者可能通过大额交易操纵价格进行套利
- **风险等级**: 中危
- **修复建议**: 实施价格影响限制，监控异常交易

**中危漏洞 2: 三明治攻击风险**
- **描述**: 交易顺序依赖可能导致三明治攻击
- **影响**: 用户交易可能被操纵，支付更高费用
- **风险等级**: 中危
- **修复建议**: 实施 MEV 保护机制

**低危漏洞 1: 精度损失**
- **描述**: 数学计算中的精度损失可能导致微小误差
- **影响**: 用户可能损失少量资金
- **风险等级**: 低危
- **修复建议**: 优化数学计算，减少精度损失

#### 3. 总体评估

Uniswap V2 整体安全性较高，核心合约设计合理，使用了多种安全防护措施：
- ✅ 重入攻击防护完善
- ✅ 权限控制严格
- ✅ 数学计算安全
- ✅ 输入验证充分

主要风险集中在闪电贷和价格操纵方面，这是 DeFi 协议的通病，需要额外的监控和保护机制。

## 🎯 学习收获

### 1. 技术收获
- 学习了真实项目的代码结构
- 理解了 DEX 的工作原理
- 掌握了闪电贷的攻击向量
- 学会了使用多种审计工具

### 2. 方法论收获
- 建立了系统化的审计流程
- 学会了重点关注高风险区域
- 掌握了漏洞报告的撰写方法
- 理解了业务逻辑的重要性

### 3. 下一步计划
- 继续审计其他 DeFi 协议
- 深入研究闪电贷攻击防护
- 学习 MEV 保护机制
- 参与开源项目的安全讨论

## 📚 参考资料

### 1. 官方资源
- [Uniswap V2 文档](https://docs.uniswap.org/protocol/V2/introduction)
- [Uniswap V2 白皮书](https://uniswap.org/whitepaper-v2.pdf)
- [GitHub 代码仓库](https://github.com/Uniswap/v2-core)

### 2. 安全研究
- [Trail of Bits 审计报告](https://github.com/trailofbits/publications/blob/master/reviews/UniswapV2.pdf)
- [ConsenSys Diligence 审计报告](https://consensys.net/diligence/audits/2020/08/uniswap-v2/)
- [DeFi Safety 评估](https://defisafety.com/app/pool/0x5C69bEe701ef814a2B6a3EDD4B1652CB9cc5aA6f)

### 3. 社区讨论
- [Uniswap Discord](https://discord.gg/uniswap)
- [Ethereum Research](https://ethresear.ch/)
- [DeFi Security](https://defisafety.com/)

## 🚀 实践建议

### 1. 继续学习
- 阅读更多审计报告
- 参与 CTF 比赛
- 加入安全社区
- 关注新的攻击向量

### 2. 建立方法论
- 制定标准化的审计流程
- 建立漏洞检查清单
- 记录每次审计的经验
- 总结最佳实践

### 3. 参与社区
- 在 GitHub 上提交 Issue
- 参与技术讨论
- 分享审计发现
- 帮助其他学习者

记住：**实践是最好的老师**！通过审计真实项目，你会学到比理论多得多的知识。

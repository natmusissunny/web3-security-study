#!/bin/bash

# 真实世界区块链项目审计启动脚本

echo "🔍 启动真实世界区块链项目审计..."
echo "=================================="

# 检查参数
if [ $# -eq 0 ]; then
    echo "用法: $0 <项目名称>"
    echo ""
    echo "可用项目:"
    echo "  uniswap-v2    - Uniswap V2 核心合约"
    echo "  compound-v2   - Compound V2 借贷协议"
    echo "  aave-v2       - Aave V2 流动性协议"
    echo "  sushiswap     - SushiSwap DEX"
    echo "  0x-protocol   - 0x Protocol 订单匹配"
    echo ""
    echo "示例: $0 uniswap-v2"
    exit 1
fi

PROJECT_NAME=$1
PROJECT_DIR="audit-${PROJECT_NAME}"

# 项目配置
declare -A PROJECT_CONFIGS
PROJECT_CONFIGS["uniswap-v2"]="https://github.com/Uniswap/v2-core.git|Uniswap V2|v2-core"
PROJECT_CONFIGS["compound-v2"]="https://github.com/compound-finance/compound-protocol.git|Compound V2|compound-protocol"
PROJECT_CONFIGS["aave-v2"]="https://github.com/aave/aave-v2-core.git|Aave V2|aave-v2-core"
PROJECT_CONFIGS["sushiswap"]="https://github.com/sushiswap/sushiswap.git|SushiSwap|sushiswap"
PROJECT_CONFIGS["0x-protocol"]="https://github.com/0xProject/0x-monorepo.git|0x Protocol|0x-monorepo"

# 检查项目是否支持
if [ -z "${PROJECT_CONFIGS[$PROJECT_NAME]}" ]; then
    echo "❌ 不支持的项目: $PROJECT_NAME"
    echo "支持的项目: ${!PROJECT_CONFIGS[@]}"
    exit 1
fi

# 解析项目配置
IFS='|' read -r REPO_URL PROJECT_TITLE PROJECT_SUBDIR <<< "${PROJECT_CONFIGS[$PROJECT_NAME]}"

echo "🎯 开始审计项目: $PROJECT_TITLE"
echo "📁 项目目录: $PROJECT_DIR"
echo "🔗 代码仓库: $REPO_URL"
echo ""

# 创建审计目录
if [ -d "$PROJECT_DIR" ]; then
    echo "⚠️  目录已存在，是否覆盖? (y/N)"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        rm -rf "$PROJECT_DIR"
    else
        echo "❌ 操作取消"
        exit 1
    fi
fi

mkdir -p "$PROJECT_DIR"
cd "$PROJECT_DIR"

echo "📥 克隆项目代码..."
git clone "$REPO_URL" .

# 进入项目子目录（如果需要）
if [ -n "$PROJECT_SUBDIR" ] && [ -d "$PROJECT_SUBDIR" ]; then
    cd "$PROJECT_SUBDIR"
    echo "📂 进入子目录: $PROJECT_SUBDIR"
fi

echo "📦 安装依赖..."

# 检查项目类型并安装依赖
if [ -f "package.json" ]; then
    echo "🔧 检测到 Node.js 项目，安装 npm 依赖..."
    npm install
    
    # 检查是否有 Hardhat
    if [ -f "hardhat.config.js" ] || [ -f "hardhat.config.ts" ]; then
        echo "⚡ 检测到 Hardhat，配置开发环境..."
        npx hardhat compile
    fi
fi

if [ -f "Cargo.toml" ]; then
    echo "🦀 检测到 Rust 项目，安装 Cargo 依赖..."
    cargo build
fi

if [ -f "Move.toml" ]; then
    echo "📦 检测到 Move 项目，安装 Move 依赖..."
    move build
fi

echo ""
echo "✅ 项目设置完成！"
echo ""

# 创建审计工作目录
mkdir -p audit-work
cd audit-work

echo "📋 创建审计工作目录结构..."
mkdir -p {analysis,tests,reports,notes}

# 创建审计配置文件
cat > audit-config.yaml << EOF
# 审计配置文件
project: $PROJECT_TITLE
auditor: [你的名字]
start_date: $(date +%Y-%m-%d)
target_contracts: []

# 审计范围
scope:
  - 权限控制
  - 重入攻击防护
  - 整数溢出检查
  - 外部调用安全
  - 业务逻辑分析
  - 经济模型评估

# 工具配置
tools:
  static_analysis:
    - slither
    - mythril
    - echidna
  testing:
    - foundry
    - hardhat
    - manual
EOF

# 创建审计检查清单
cat > audit-checklist.md << EOF
# 审计检查清单

## 🔒 安全检查项

### 权限控制
- [ ] 管理员函数是否受保护
- [ ] 角色权限是否合理
- [ ] 升级机制是否安全
- [ ] 多签机制是否实现

### 重入攻击防护
- [ ] 外部调用前是否更新状态
- [ ] 是否使用 ReentrancyGuard
- [ ] 回调函数是否安全
- [ ] 状态一致性检查

### 整数溢出检查
- [ ] 数学运算是否安全
- [ ] 是否使用 SafeMath
- [ ] 边界条件处理
- [ ] 数值范围验证

### 外部调用安全
- [ ] 外部合约验证
- [ ] 回调函数安全
- [ ] 闪电贷攻击防护
- [ ] 预言机操纵防护

### 业务逻辑分析
- [ ] 经济模型是否合理
- [ ] 状态一致性检查
- [ ] 竞态条件处理
- [ ] 异常情况处理

## 📝 审计记录

### 发现的问题
1. 
2. 
3. 

### 修复建议
1. 
2. 
3. 

### 学习心得
- 
- 
- 
EOF

# 创建测试模板
cat > test-template.sol << EOF
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "forge-std/Test.sol";

/**
 * @title 审计测试模板
 * @dev 用于测试发现的安全问题
 */
contract AuditTest is Test {
    
    function setUp() public {
        // 设置测试环境
    }
    
    function testVulnerability1() public {
        // 测试漏洞 1
        // 描述：
        // 预期结果：
    }
    
    function testVulnerability2() public {
        // 测试漏洞 2
        // 描述：
        // 预期结果：
    }
    
    function testFuzz_InputValidation(uint256 input) public {
        // 模糊测试输入验证
        vm.assume(input > 0 && input < 1e20);
        
        // 测试逻辑
    }
}
EOF

# 创建报告模板
cat > report-template.md << EOF
# 安全审计报告

## 项目信息
- **项目名称**: $PROJECT_TITLE
- **审计时间**: $(date +%Y-%m-%d)
- **审计人员**: [你的名字]
- **审计范围**: [描述审计的合约和功能]

## 执行摘要
- **审计范围**: 
- **关键发现**: 
- **风险等级**: 
- **总体评估**: 

## 详细发现

### 高危漏洞
1. [漏洞标题]
   - **描述**: 
   - **影响**: 
   - **风险等级**: 高危
   - **修复建议**: 
   - **代码位置**: 

### 中危漏洞
1. [漏洞标题]
   - **描述**: 
   - **影响**: 
   - **风险等级**: 中危
   - **修复建议**: 

### 低危漏洞
1. [漏洞标题]
   - **描述**: 
   - **影响**: 
   - **风险等级**: 低危
   - **修复建议**: 

## 建议
### 短期修复
- 

### 长期改进
- 

### 最佳实践
- 

## 附录
### 审计工具
- Slither: 
- Mythril: 
- Echidna: 
- 手动审查: 

### 参考资料
- 项目文档: 
- 相关研究: 
- 历史漏洞: 
EOF

echo "📁 审计工作目录结构:"
echo "  audit-work/"
echo "  ├── analysis/     # 分析结果"
echo "  ├── tests/        # 测试文件"
echo "  ├── reports/      # 报告文件"
echo "  ├── notes/        # 笔记文件"
echo "  ├── audit-config.yaml    # 审计配置"
echo "  ├── audit-checklist.md   # 检查清单"
echo "  ├── test-template.sol    # 测试模板"
echo "  └── report-template.md   # 报告模板"
echo ""

echo "🚀 下一步操作:"
echo "1. 进入项目目录: cd $PROJECT_DIR"
echo "2. 进入审计工作目录: cd audit-work"
echo "3. 开始代码审查: 阅读主要合约文件"
echo "4. 运行静态分析: slither .. --print human-summary"
echo "5. 编写测试用例: 基于 test-template.sol"
echo "6. 记录审计发现: 使用 audit-checklist.md"
echo "7. 撰写审计报告: 基于 report-template.md"
echo ""

echo "📚 推荐学习资源:"
echo "- 项目官方文档"
echo "- 历史审计报告"
echo "- 社区讨论和问题"
echo "- 相关技术论文"
echo ""

echo "✅ 审计项目启动完成！"
echo "�� 现在开始你的真实世界审计之旅吧！"

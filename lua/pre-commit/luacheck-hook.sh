#!/usr/bin/env bash

# 获取即将提交的 Lua 文件列表
lua_files=$(git diff --cached --name-only --diff-filter=AM | grep -E '\.lua$')

# 如果没有 Lua 文件，直接退出
if [[ -z "$lua_files" ]]; then
    exit 0
fi

# 对 Lua 文件运行 luacheck 检查
result=$(luacheck $lua_files --config .luacheckrc 2>&1)

# 检查是否有错误或警告
if [[ "$result" =~ .*:.*:.*: ]]; then
    echo "Luacheck 发现以下问题:"
    echo "$result"
    echo ""

    # 将 luacheck 结果保存到临时文件
    echo "$result" > /tmp/luacheck_result.txt

    # 创建简短的错误消息
    err_msg="检测到 Lua 代码问题，详情请查看控制台输出"

    # 根据不同操作系统类型处理
    if [[ "$OSTYPE" == "msys" || "$OSTYPE" == "win32" || "$OSTYPE" == "cygwin" ]]; then
        # Windows 环境下使用 PowerShell 创建弹出窗口

        # 使用 PowerShell 显示带有"是/否"选项的弹出窗口 (使用 & 符号在后台运行)
        powershell.exe -Command "Add-Type -AssemblyName System.Windows.Forms; \
        \$result = [System.Windows.Forms.MessageBox]::Show('Luacheck 发现问题，是否继续提交？', \
        'Luacheck 警告', \
        [System.Windows.Forms.MessageBoxButtons]::YesNo, \
        [System.Windows.Forms.MessageBoxIcon]::Warning); \
        if (\$result -eq [System.Windows.Forms.DialogResult]::No) { exit 1 } else { exit 0 }" &

        # 等待 PowerShell 进程完成
        wait $!

        # 检查 PowerShell 的退出状态
        if [ $? -ne 0 ]; then
            echo "已选择中止提交。"
            exit 1
        else
            echo "已选择继续提交，尽管存在问题。"
        fi
    else
        # 其他操作系统环境下，使用命令行交互
        echo "$err_msg"
        echo "是否继续提交？ [y/N]"
        read -n 1 -r response
        echo

        if [[ ! "$response" =~ ^[Yy]$ ]]; then
            echo "已选择中止提交。"
            exit 1
        else
            echo "已选择继续提交，尽管存在问题。"
        fi
    fi
else
    echo "所有 Lua 文件通过 luacheck 检查。"
fi

# 如果没有问题或用户选择继续，允许提交
exit 0

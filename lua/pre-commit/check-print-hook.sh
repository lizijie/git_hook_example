#!/usr/bin/env bash

# 获取即将提交的 Lua 文件列表
lua_files=$(git diff --cached --name-only --diff-filter=AM | grep -E '\.lua$')

# 如果没有 Lua 文件，直接退出
if [[ -z "$lua_files" ]]; then
    exit 0
fi

# 检查 print 调试日志
print_found=false
print_files=""

for file in $lua_files; do
    # 检查文件中是否有非注释中的 print 语句
    # 使用 grep 排除注释行中的 print
    if grep -v "^[[:space:]]*--" "$file" | grep -q "print("; then
        print_found=true
        print_files="$print_files\n  - $file"
        
        # 获取包含 print 的行号和内容，排除注释行
        print_lines=$(grep -n "print(" "$file" | grep -v "^[[:digit:]]\+:[[:space:]]*--" | head -n 5)
        print_files="$print_files\n    $print_lines"
        
        # 如果有超过5行的 print 语句，显示省略信息
        total_prints=$(grep "print(" "$file" | grep -v "^[[:space:]]*--" | wc -l)
        if [ "$total_prints" -gt 5 ]; then
            print_files="$print_files\n    ... 以及其他 $(($total_prints - 5)) 处 print 语句"
        fi
    fi
done

if [ "$print_found" = true ]; then
    echo -e "警告: 以下文件中发现 print 调试语句:$print_files"
    
    # 根据不同操作系统类型处理
    if [[ "$OSTYPE" == "msys" || "$OSTYPE" == "win32" || "$OSTYPE" == "cygwin" ]]; then
        # Windows 环境下使用 PowerShell 创建弹出窗口
        powershell.exe -Command "Add-Type -AssemblyName System.Windows.Forms; \
        \$result = [System.Windows.Forms.MessageBox]::Show('发现 print 调试语句，是否继续提交？', \
        'Print 语句警告', \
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
            echo "已选择继续提交，尽管存在 print 语句。"
        fi
    else
        # 其他操作系统环境下，使用命令行交互
        echo "发现 print 调试语句，是否继续提交？ [y/N]"
        read -n 1 -r response
        echo

        if [[ ! "$response" =~ ^[Yy]$ ]]; then
            echo "已选择中止提交。"
            exit 1
        else
            echo "已选择继续提交，尽管存在 print 语句。"
        fi
    fi
fi

# 成功完成
exit 0

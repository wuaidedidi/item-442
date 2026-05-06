"""
项目打包脚本
排除不需要的文件，生成轻量级交付包
"""
import os
import zipfile
from pathlib import Path

# 项目根目录
PROJECT_DIR = Path(__file__).parent
PROJECT_NAME = PROJECT_DIR.name
ZIP_NAME = "label-442.zip"

# 需要排除的目录和文件
EXCLUDE_DIRS = {
    'node_modules',
    'venv',
    '.venv',
    '__pycache__',
    '.git',
    '.idea',
    '.vscode',
    '.playwright-mcp',
    'docs',
    'target',
    '.agent',
    '.gemini',
    'dist',
    'build',
    '.pytest_cache',
    '.mypy_cache',
    'coverage',
    '.nyc_output',
    'logs',
    'uploads',
}

EXCLUDE_FILES = {
    '.gitignore',
    '.dockerignore',
    '.env',
    '.env.local',
    '.env.development',
    '.env.production',
    'result.md',
    'rule.md',
    'Rule.md',
    'Result.md',
    '.DS_Store',
    'Thumbs.db',
    '*.pyc',
    '*.pyo',
    '*.log',
    '*.tmp',
    '*.bak',
    ZIP_NAME,  # 排除自身
}

EXCLUDE_EXTENSIONS = {
    '.pyc',
    '.pyo',
    '.log',
    '.tmp',
    '.bak',
    '.swp',
    '.swo',
}

def should_exclude(path: Path, root: Path) -> bool:
    """判断是否应该排除该路径"""
    rel_path = path.relative_to(root)
    parts = rel_path.parts
    
    # 检查目录
    for part in parts:
        if part in EXCLUDE_DIRS:
            return True
    
    # 检查文件
    if path.is_file():
        if path.name in EXCLUDE_FILES:
            return True
        if path.suffix in EXCLUDE_EXTENSIONS:
            return True
    
    return False

def create_zip():
    """创建压缩包"""
    zip_path = PROJECT_DIR / ZIP_NAME
    
    # 如果已存在则删除
    if zip_path.exists():
        zip_path.unlink()
    
    file_count = 0
    
    with zipfile.ZipFile(zip_path, 'w', zipfile.ZIP_DEFLATED) as zf:
        for root, dirs, files in os.walk(PROJECT_DIR):
            root_path = Path(root)
            
            # 过滤目录（原地修改以阻止递归进入）
            dirs[:] = [d for d in dirs if d not in EXCLUDE_DIRS]
            
            for file in files:
                file_path = root_path / file
                
                if should_exclude(file_path, PROJECT_DIR):
                    continue
                
                # 计算在压缩包中的相对路径
                arc_name = file_path.relative_to(PROJECT_DIR)
                zf.write(file_path, arc_name)
                file_count += 1
    
    # 显示结果
    zip_size = zip_path.stat().st_size
    size_mb = zip_size / (1024 * 1024)
    
    print(f"✅ 打包完成!")
    print(f"📦 文件名: {ZIP_NAME}")
    print(f"📁 文件数: {file_count}")
    print(f"💾 大小: {size_mb:.2f} MB")
    print(f"📍 位置: {zip_path}")

if __name__ == "__main__":
    create_zip()

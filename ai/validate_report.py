#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
AI Linux 故障诊断报告结构校验模块。

检查报告章节、问题编号、排查建议和风险等级表的一致性。
不判断 AI 诊断结论的技术正确性。
"""

import argparse
import re
import sys
from pathlib import Path


SECTION_MARKERS = {
    "summary": "## 诊断摘要",
    "overview": "## 一、总体情况",
    "issues": "## 二、发现的问题",
    "analysis": "## 三、问题原因分析",
    "suggestions": "## 四、排查建议",
    "risk": "## 五、风险等级",
    "conclusion": "## 六、总结",
}


def get_section(content, start_marker, end_marker=None):
    """提取指定报告章节内容。"""

    start = content.find(start_marker)

    if start == -1:
        return None

    start += len(start_marker)

    if end_marker is None:
        return content[start:]

    end = content.find(end_marker, start)

    if end == -1:
        return None

    return content[start:end]


def extract_pairs(section, pattern):
    """提取问题编号与优先级编号。"""

    if section is None:
        return []

    return [
        (int(match.group(1)), int(match.group(2)))
        for match in re.finditer(pattern, section, re.MULTILINE)
    ]


def check_pairs(name, pairs, errors):
    """检查编号重复和连续性。"""

    if not pairs:
        errors.append("{}：没有提取到问题编号".format(name))
        return

    numbers = [item[0] for item in pairs]
    priorities = [item[1] for item in pairs]

    if len(numbers) != len(set(numbers)):
        errors.append("{}：存在重复的问题编号".format(name))

    if len(priorities) != len(set(priorities)):
        errors.append("{}：存在重复的优先级编号".format(name))

    expected = list(range(1, len(numbers) + 1))

    if sorted(numbers) != expected:
        errors.append(
            "{}：问题编号不连续，实际为 {}".format(name, numbers)
        )

    if sorted(priorities) != expected:
        errors.append(
            "{}：优先级编号不连续，实际为 {}".format(
                name, priorities
            )
        )

    if numbers != priorities:
        errors.append(
            "{}：问题编号与优先级编号不对应".format(name)
        )



def check_summary_consistency(summary_section, issue_section, errors):
    """检查摘要分类统计与正文实际问题是否一致。"""

    categories = [
        "已确认异常",
        "待核实事项",
        "潜在风险",
        "警告或信息项",
    ]

    # 提取正文中各分类的问题编号
    body_categories = {name: [] for name in categories}
    current_category = None

    for line in issue_section.splitlines():
        category_match = re.match(
            r"^### (已确认异常|待核实事项|潜在风险|警告或信息项)\s*$",
            line.strip(),
        )

        if category_match:
            current_category = category_match.group(1)
            continue

        issue_match = re.match(
            r"^#### 问题(\d+)【P\d+】",
            line.strip(),
        )

        if issue_match and current_category:
            body_categories[current_category].append(
                int(issue_match.group(1))
            )

    # 提取摘要统计表中的分类、数量和问题编号
    summary_categories = {}

    for line in summary_section.splitlines():
        match = re.match(
            r"^\|\s*(已确认异常|待核实事项|潜在风险|警告或信息项)"
            r"\s*\|\s*(\d+)\s*\|\s*(.*?)\s*\|$",
            line.strip(),
        )

        if not match:
            continue

        category = match.group(1)
        count = int(match.group(2))
        id_text = match.group(3)

        if category in summary_categories:
            errors.append(
                "诊断摘要：分类 {} 出现重复统计".format(category)
            )
            continue

        summary_ids = [
            int(number)
            for number in re.findall(r"问题(\d+)", id_text)
        ]

        summary_categories[category] = {
            "count": count,
            "ids": summary_ids,
        }

    # 检查四种分类是否全部存在
    for category in categories:
        if category not in summary_categories:
            errors.append(
                "诊断摘要：缺少分类统计 {}".format(category)
            )
            continue

        summary_count = summary_categories[category]["count"]
        summary_ids = summary_categories[category]["ids"]
        body_ids = body_categories[category]

        # 检查摘要数量与编号数量是否一致
        if summary_count != len(summary_ids):
            errors.append(
                "诊断摘要：{} 数量为 {}，但列出 {} 个问题编号".format(
                    category, summary_count, len(summary_ids)
                )
            )

        # 检查摘要数量与正文实际数量是否一致
        if summary_count != len(body_ids):
            errors.append(
                "诊断摘要：{} 数量为 {}，正文实际为 {}".format(
                    category, summary_count, len(body_ids)
                )
            )

        # 检查摘要问题编号与正文问题编号是否一致
        if summary_ids != body_ids:
            errors.append(
                "诊断摘要：{} 问题编号与正文不一致，"
                "摘要为 {}，正文为 {}".format(
                    category, summary_ids, body_ids
                )
            )

    # 检查摘要分类数量之和
    if len(summary_categories) == len(categories):
        summary_total = sum(
            item["count"] for item in summary_categories.values()
        )

        body_total = sum(
            len(numbers) for numbers in body_categories.values()
        )

        if summary_total != body_total:
            errors.append(
                "诊断摘要：分类数量合计为 {}，正文问题总数为 {}".format(
                    summary_total, body_total
                )
            )


def validate_report(report_content):
    """校验报告结构，返回错误列表。"""

    errors = []

    # 1. 检查必要章节
    for name, marker in SECTION_MARKERS.items():
        if marker not in report_content:
            errors.append("缺少必要章节：{}".format(marker))

    if errors:
        return errors

    # 2. 提取三个关键章节
    issue_section = get_section(
        report_content,
        SECTION_MARKERS["issues"],
        SECTION_MARKERS["analysis"],
    )

    suggestion_section = get_section(
        report_content,
        SECTION_MARKERS["suggestions"],
        SECTION_MARKERS["risk"],
    )

    risk_section = get_section(
        report_content,
        SECTION_MARKERS["risk"],
        SECTION_MARKERS["conclusion"],
    )

    # 3. 检查诊断摘要与正文分类是否一致
    summary_section = get_section(
        report_content,
        SECTION_MARKERS["summary"],
        SECTION_MARKERS["overview"],
    )

    check_summary_consistency(
        summary_section,
        issue_section,
        errors,
    )

    # 4. 提取问题编号和优先级
    issue_pairs = extract_pairs(
        issue_section,
        r"^#### 问题(\d+)【P(\d+)】",
    )

    suggestion_pairs = extract_pairs(
        suggestion_section,
        r"^### 问题(\d+)（P(\d+)）",
    )

    risk_pairs = extract_pairs(
        risk_section,
        r"^\| 问题(\d+) \|.*?\| P(\d+) \|",
    )

    # 5. 检查各章节编号本身是否合理
    check_pairs("发现的问题", issue_pairs, errors)
    check_pairs("排查建议", suggestion_pairs, errors)
    check_pairs("风险等级表", risk_pairs, errors)

    # 6. 检查三个章节是否一一对应
    if issue_pairs and suggestion_pairs:
        if issue_pairs != suggestion_pairs:
            errors.append("排查建议与发现的问题不一致")

    if issue_pairs and risk_pairs:
        if issue_pairs != risk_pairs:
            errors.append("风险等级表与发现的问题不一致")

    return errors


def main():
    parser = argparse.ArgumentParser(
        description="AI Linux 故障诊断报告结构校验工具"
    )

    parser.add_argument(
        "report",
        type=Path,
        help="需要校验的 Markdown 报告路径",
    )

    args = parser.parse_args()

    if not args.report.is_file():
        print("错误：报告文件不存在：{}".format(args.report))
        return 1

    try:
        content = args.report.read_text(encoding="utf-8")
    except OSError as exc:
        print("错误：报告读取失败：{}".format(exc))
        return 1

    errors = validate_report(content)

    print("===== AI Linux 诊断报告结构校验 =====")
    print("报告文件：{}".format(args.report))

    if errors:
        print("校验结果：未通过")
        for index, error in enumerate(errors, 1):
            print("{}. {}".format(index, error))
        return 1

    print("校验结果：通过")
    print("必要章节：完整")
    print("问题编号：连续且无重复")
    print("排查建议：与问题编号对应")
    print("风险等级表：与问题编号对应")

    return 0


if __name__ == "__main__":
    sys.exit(main())

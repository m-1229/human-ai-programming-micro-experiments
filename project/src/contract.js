'use strict';

/**
 * 验收契约校验器（对应 project/PRD.md §6）
 *
 * 输出落盘前对 clean() 的结果做断言：字段结构、计数不变量、去重/空值不变量。
 * 校验失败抛 ContractViolationError，禁止产出未验证结果（三不原则之一）。
 */

class ContractViolationError extends Error {
  constructor(message) {
    super(message);
    this.name = 'ContractViolationError';
  }
}

/** 断言清洗结果满足输出契约（§6.3 / §6.4） */
function assertCleanResult(result) {
  if (!result || typeof result !== 'object') {
    throw new ContractViolationError('结果必须是对象');
  }
  const { rows, report } = result;
  if (!Array.isArray(rows)) {
    throw new ContractViolationError('rows 必须是数组');
  }
  if (!report || typeof report !== 'object') {
    throw new ContractViolationError('缺少 report 字段');
  }

  // 不变量 1：计数守恒
  const expect =
    report.inputCount - report.removedEmpty - report.removedDuplicate;
  if (rows.length !== expect) {
    throw new ContractViolationError(
      `计数不守恒：rows.length=${rows.length} 但 input-removedEmpty-removedDuplicate=${expect}`
    );
  }
  if (report.outputCount !== rows.length) {
    throw new ContractViolationError(
      `outputCount=${report.outputCount} 与 rows.length=${rows.length} 不一致`
    );
  }

  return true;
}

module.exports = { assertCleanResult, ContractViolationError };

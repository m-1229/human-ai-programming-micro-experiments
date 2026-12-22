'use strict';

// 活动事件契约校验器（JSON Schema draft 2020-12，Ajv 严格模式）。
// 采集端与统计端都必须在边界上调用 assertActivityEvent，校验失败时抛出
// ContractViolationError（明确指出出错字段），而不是把错误结构继续传到下游。

const fs = require('node:fs');
const path = require('node:path');
const Ajv2020 = require('ajv/dist/2020');
const addFormats = require('ajv-formats');

const SCHEMA_PATH = path.join(__dirname, '..', '..', 'docs', 'contracts', 'activity-event.schema.json');
const schema = JSON.parse(fs.readFileSync(SCHEMA_PATH, 'utf8'));

const ajv = new Ajv2020({ allErrors: true, strict: true });
addFormats(ajv);
const validate = ajv.compile(schema);

class ContractViolationError extends Error {
  constructor(source, errors) {
    const details = errors
      .map((e) => `${e.instancePath || '/'} ${e.message}${e.params && e.params.additionalProperty ? ` (${e.params.additionalProperty})` : ''}`)
      .join('; ');
    super(`[${source}] ActivityEvent 契约校验失败: ${details}`);
    this.name = 'ContractViolationError';
    this.source = source;
    this.details = errors;
  }
}

/**
 * 不抛错地校验一条记录是否符合 ActivityEvent 契约。
 * @returns {{ok: boolean, errors: Array<object>}}
 */
function validateActivityEvent(record) {
  const ok = validate(record);
  return { ok, errors: ok ? [] : validate.errors };
}

/**
 * 断言记录符合 ActivityEvent 契约，不符合则抛出 ContractViolationError。
 * @param {object} record
 * @param {string} source 调用边界名称，例如 collector / aggregator
 */
function assertActivityEvent(record, source = 'unknown') {
  if (!validate(record)) {
    throw new ContractViolationError(source, validate.errors);
  }
  return record;
}

module.exports = {
  SCHEMA_PATH,
  ContractViolationError,
  validateActivityEvent,
  assertActivityEvent,
};

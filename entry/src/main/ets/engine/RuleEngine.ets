import {
  Condition, DeviceState, DeviceType, EngineResult, EnvContext, EnvField,
  Operator, Rule, RuleAction, RuleRecord
} from '../model/Models'

/** 环境字段取值，缺失或越界时返回 NaN 供上层兜底 */
function readEnv(env: EnvContext, field: EnvField): number {
  if (field === EnvField.TEMPERATURE) {
    return typeof env.temperature === 'number' ? env.temperature : NaN
  }
  if (field === EnvField.LIGHT) {
    return typeof env.light === 'number' ? env.light : NaN
  }
  return typeof env.air === 'number' ? env.air : NaN
}

/** 单个条件是否成立；阈值或当前值非法时返回 false，避免误触发 */
export function matchCondition(env: EnvContext, cond: Condition): boolean {
  const current = readEnv(env, cond.field)
  if (!Number.isFinite(current) || !Number.isFinite(cond.threshold)) {
    return false
  }
  switch (cond.operator) {
    case Operator.GT:
      return current > cond.threshold
    case Operator.LT:
      return current < cond.threshold
    case Operator.EQ:
      // 等值比较保留 0.1 容差，避免浮点误差
      return Math.abs(current - cond.threshold) <= 0.1
    default:
      return false
  }
}

/** 一条规则的全部条件是否满足；空条件视为无效规则，不触发 */
function ruleMatched(env: EnvContext, rule: Rule): boolean {
  if (rule.conditions.length === 0) {
    return false
  }
  const results: boolean[] = rule.conditions.map((c: Condition) => matchCondition(env, c))
  if (rule.logic === 'OR') {
    return results.some((v: boolean) => v)
  }
  return results.every((v: boolean) => v)
}

/** 条件快照文案，用于执行记录留痕 */
function snapshot(rule: Rule): string {
  return rule.conditions.map((c: Condition) =>
    `${c.field} ${c.operator} ${c.threshold}`).join(` ${rule.logic} `)
}

/** 动作文案 */
function actionText(a: RuleAction): string {
  return `${a.device} ${a.targetPower ? '开' : '关'}${a.level > 0 ? `(档位${a.level})` : ''}`
}

/** 初始设备状态：全部关闭 */
function initialStates(): Record<DeviceType, DeviceState> {
  const states = {} as Record<DeviceType, DeviceState>
  const all: DeviceType[] = [DeviceType.LIGHT, DeviceType.AIR_CONDITIONER,
    DeviceType.CURTAIN, DeviceType.FAN]
  all.forEach((t: DeviceType) => {
    states[t] = { type: t, power: false, level: 0 }
  })
  return states
}

/**
 * 规则引擎：根据环境输入评估全部启用规则，按优先级执行并处理设备冲突。
 * 纯函数实现，不依赖界面与持久化，便于单元测试直接调用。
 */
export class RuleEngine {
  /**
   * @param env 模拟环境数据
   * @param rules 全部规则（含停用规则）
   * @param baseStates 上一轮设备状态，作为本次计算的初始值
   */
  run(env: EnvContext, rules: Rule[],
    baseStates?: Record<DeviceType, DeviceState>): EngineResult {
    const deviceStates: Record<DeviceType, DeviceState> =
      baseStates ? JSON.parse(JSON.stringify(baseStates)) : initialStates()

    // 1. 仅评估启用规则；2. 按优先级降序、id 升序稳定排序，确定执行顺序
    const enabled: Rule[] = rules.filter((r: Rule) => r.enabled)
    const ordered: Rule[] = enabled.slice().sort((a: Rule, b: Rule) => {
      if (b.priority !== a.priority) {
        return b.priority - a.priority
      }
      return a.id.localeCompare(b.id)
    })

    const records: RuleRecord[] = []
    // 记录每个设备最近一次生效的规则，用于冲突覆盖说明
    const owner: Record<string, string> = {}
    let order = 0

    ordered.forEach((rule: Rule) => {
      const matched = ruleMatched(env, rule)
      const actionsTaken: string[] = []
      let conflictNote = ''

      if (matched) {
        order += 1
        // 逐条动作落地；同一设备被更高优先级规则占用时，后到的动作被覆盖
        rule.actions.forEach((action: RuleAction) => {
          const prevOwner = owner[action.device]
          if (prevOwner && prevOwner !== rule.id) {
            conflictNote = `设备${action.device}已由规则${prevOwner}控制，本次动作按优先级被覆盖`
            return
          }
          deviceStates[action.device] = {
            type: action.device,
            power: action.targetPower,
            level: action.level
          }
          owner[action.device] = rule.id
          actionsTaken.push(actionText(action))
        })
      }

      records.push({
        ruleId: rule.id,
        ruleName: rule.name,
        triggered: matched,
        conditionSnapshot: snapshot(rule),
        actionsTaken,
        order: matched ? order : 0,
        conflictNote,
        timestamp: Date.now()
      })
    })

    return { deviceStates, records, env }
  }
}

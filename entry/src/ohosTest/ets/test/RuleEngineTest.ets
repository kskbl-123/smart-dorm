import { describe, it, expect } from '@ohos/hypium'
import { RuleEngine, matchCondition } from '../../../main/ets/engine/RuleEngine'
import {
  Condition, DeviceType, EnvContext, EnvField, Logic, Operator, Rule, RuleAction
} from '../../../main/ets/model/Models'

interface RuleSeed {
  id?: string
  name?: string
  enabled?: boolean
  priority?: number
  logic?: Logic
  conditions: Condition[]
  actions: RuleAction[]
  remark?: string
}

function nextId(): string {
  return `t_${Math.floor(Math.random() * 100000)}`
}

function makeRule(seed: RuleSeed): Rule {
  const rule: Rule = {
    id: seed.id ? seed.id : nextId(),
    name: seed.name ? seed.name : '测试规则',
    enabled: seed.enabled === undefined ? true : seed.enabled,
    priority: seed.priority ? seed.priority : 10,
    logic: seed.logic ? seed.logic : 'AND',
    conditions: seed.conditions,
    actions: seed.actions,
    remark: seed.remark ? seed.remark : ''
  }
  return rule
}

const baseEnv: EnvContext = { temperature: 26, light: 300, air: 40 }

export default function ruleEngineTest(): void {
  describe('RuleEngineTest', () => {
    // 正常用例 1：双条件 AND 同时满足，空调与风扇按动作执行
    it('normal_and_condition_triggers_ac_and_fan', 0, () => {
      const rule: Rule = makeRule({
        name: '高温高湿降温',
        priority: 40,
        conditions: [
          { field: EnvField.TEMPERATURE, operator: Operator.GT, threshold: 28 },
          { field: EnvField.AIR, operator: Operator.GT, threshold: 60 }
        ],
        actions: [
          { device: DeviceType.AIR_CONDITIONER, targetPower: true, level: 26 },
          { device: DeviceType.FAN, targetPower: true, level: 2 }
        ]
      })
      const env: EnvContext = { temperature: 30, light: 300, air: 70 }
      const result = new RuleEngine().run(env, [rule])
      expect(result.deviceStates[DeviceType.AIR_CONDITIONER].power).assertTrue()
      expect(result.deviceStates[DeviceType.AIR_CONDITIONER].level).assertEqual(26)
      expect(result.deviceStates[DeviceType.FAN].power).assertTrue()
      expect(result.records[0].triggered).assertTrue()
    })

    // 正常用例 2：光照不足触发补光，灯开、窗帘关
    it('normal_low_light_turns_on_light', 0, () => {
      const rule: Rule = makeRule({
        conditions: [
          { field: EnvField.LIGHT, operator: Operator.LT, threshold: 150 }
        ],
        actions: [
          { device: DeviceType.LIGHT, targetPower: true, level: 1 },
          { device: DeviceType.CURTAIN, targetPower: false, level: 0 }
        ]
      })
      const env: EnvContext = { temperature: 26, light: 80, air: 40 }
      const result = new RuleEngine().run(env, [rule])
      expect(result.deviceStates[DeviceType.LIGHT].power).assertTrue()
      expect(result.deviceStates[DeviceType.CURTAIN].power).assertFalse()
    })

    // 边界用例 3：阈值等值边界，GT 在等于时不触发，EQ 在等于时触发
    it('boundary_equal_threshold_gt_and_eq', 0, () => {
      const gt: boolean = matchCondition(baseEnv,
        { field: EnvField.TEMPERATURE, operator: Operator.GT, threshold: 26 })
      expect(gt).assertFalse()
      const eq: boolean = matchCondition(baseEnv,
        { field: EnvField.TEMPERATURE, operator: Operator.EQ, threshold: 26 })
      expect(eq).assertTrue()
    })

    // 边界用例 4：同一设备被两条规则控制，高优先级规则动作覆盖低优先级
    it('boundary_conflict_high_priority_wins', 0, () => {
      const low: Rule = makeRule({
        id: 'low', priority: 10,
        conditions: [{ field: EnvField.AIR, operator: Operator.GT, threshold: 30 }],
        actions: [{ device: DeviceType.FAN, targetPower: false, level: 0 }]
      })
      const high: Rule = makeRule({
        id: 'high', priority: 40,
        conditions: [{ field: EnvField.AIR, operator: Operator.GT, threshold: 30 }],
        actions: [{ device: DeviceType.FAN, targetPower: true, level: 3 }]
      })
      const env: EnvContext = { temperature: 26, light: 300, air: 50 }
      const result = new RuleEngine().run(env, [low, high])
      expect(result.deviceStates[DeviceType.FAN].power).assertTrue()
      expect(result.deviceStates[DeviceType.FAN].level).assertEqual(3)
    })

    // 异常用例 5：空条件或阈值非法，规则不触发且不抛异常
    it('abnormal_empty_condition_or_nan_threshold_no_trigger', 0, () => {
      const empty: Rule = makeRule({ conditions: [], actions: [] })
      const nan: Rule = makeRule({
        conditions: [{ field: EnvField.TEMPERATURE, operator: Operator.GT, threshold: NaN }],
        actions: []
      })
      const result = new RuleEngine().run(baseEnv, [empty, nan])
      expect(result.records[0].triggered).assertFalse()
      expect(result.records[1].triggered).assertFalse()
    })

    // 异常用例 6：环境数据越界，非法输入被兜底，引擎不崩溃
    it('abnormal_out_of_range_env_fallback', 0, () => {
      const rule: Rule = makeRule({
        conditions: [{ field: EnvField.TEMPERATURE, operator: Operator.GT, threshold: 28 }],
        actions: [{ device: DeviceType.LIGHT, targetPower: true, level: 1 }]
      })
      const env: EnvContext = { temperature: -50, light: NaN, air: 150 }
      let crashed: boolean = false
      try {
        new RuleEngine().run(env, [rule])
      } catch (e) {
        crashed = true
      }
      expect(crashed).assertFalse()
    })

    // 补充：停用规则不参与评估，不进入执行记录，也不改变设备状态
    it('disabled_rule_is_skipped', 0, () => {
      const rule: Rule = makeRule({
        enabled: false,
        conditions: [{ field: EnvField.TEMPERATURE, operator: Operator.GT, threshold: 20 }],
        actions: [{ device: DeviceType.LIGHT, targetPower: true, level: 1 }]
      })
      const result = new RuleEngine().run(baseEnv, [rule])
      expect(result.records.length).assertEqual(0)
      expect(result.deviceStates[DeviceType.LIGHT].power).assertFalse()
    })
  })
}

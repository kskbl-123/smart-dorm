import { common } from '@kit.AbilityKit'
import { RuleEngine } from '../engine/RuleEngine'
import { PreferenceStore } from '../store/PreferenceStore'
import {
  Condition, DeviceState, DeviceType, EnvContext, EnvField, Logic, Operator,
  Rule, RuleAction, RuleRecord
} from '../model/Models'

/** 生成规则 id */
function nextId(): string {
  return `rule_${Date.now().toString(36)}_${Math.floor(Math.random() * 1000)}`
}

/** 默认规则：四条规则，R1 为双条件 AND 规则 */
export function defaultRules(): Rule[] {
  const r1: Rule = {
    id: nextId(),
    name: '高温高湿联动降温',
    enabled: true,
    priority: 40,
    logic: 'AND',
    conditions: [
      { field: EnvField.TEMPERATURE, operator: Operator.GT, threshold: 28 },
      { field: EnvField.AIR, operator: Operator.GT, threshold: 60 }
    ],
    actions: [
      { device: DeviceType.AIR_CONDITIONER, targetPower: true, level: 26 },
      { device: DeviceType.FAN, targetPower: true, level: 2 }
    ],
    remark: '室温高于28℃且空气指数高于60时，开空调制冷并开启风扇'
  }
  const r2: Rule = {
    id: nextId(),
    name: '昏暗自动补光',
    enabled: true,
    priority: 10,
    logic: 'AND',
    conditions: [
      { field: EnvField.LIGHT, operator: Operator.LT, threshold: 150 }
    ],
    actions: [
      { device: DeviceType.LIGHT, targetPower: true, level: 1 },
      { device: DeviceType.CURTAIN, targetPower: false, level: 0 }
    ],
    remark: '光照低于150lux时开灯并收拢窗帘'
  }
  const r3: Rule = {
    id: nextId(),
    name: '低温制热保温',
    enabled: true,
    priority: 20,
    logic: 'AND',
    conditions: [
      { field: EnvField.TEMPERATURE, operator: Operator.LT, threshold: 16 }
    ],
    actions: [
      { device: DeviceType.AIR_CONDITIONER, targetPower: true, level: 22 },
      { device: DeviceType.CURTAIN, targetPower: false, level: 0 }
    ],
    remark: '室温低于16℃时空调制热并关窗帘保温'
  }
  const r4: Rule = {
    id: nextId(),
    name: '空气污染通风',
    enabled: true,
    priority: 30,
    logic: 'AND',
    conditions: [
      { field: EnvField.AIR, operator: Operator.GT, threshold: 80 }
    ],
    actions: [
      { device: DeviceType.FAN, targetPower: true, level: 3 },
      { device: DeviceType.CURTAIN, targetPower: true, level: 0 }
    ],
    remark: '空气指数高于80时开风扇换气并拉开窗帘'
  }
  return [r1, r2, r3, r4]
}

/** 页面与规则引擎之间的状态中枢 */
export class DormViewModel {
  private engine: RuleEngine = new RuleEngine()
  private store: PreferenceStore = new PreferenceStore()

  rules: Rule[] = []
  env: EnvContext = { temperature: 30, light: 300, air: 70 }
  deviceStates: Record<DeviceType, DeviceState> | null = null
  records: RuleRecord[] = []

  init(context: common.UIAbilityContext): void {
    this.store.init(context)
    this.rules = this.store.loadRules()
    if (this.rules.length === 0) {
      this.rules = defaultRules()
    }
    this.env = this.store.loadEnv()
    this.deviceStates = this.store.loadDevices()
    this.records = this.store.loadRecords()
    this.persist()
  }

  /** 按当前环境执行一次演练并落盘 */
  simulate(): void {
    const result = this.engine.run(this.env, this.rules, this.deviceStates ?? undefined)
    this.deviceStates = result.deviceStates
    this.records = result.records
    this.persist()
  }

  addRule(rule: Rule): void {
    rule.id = nextId()
    this.rules.push(rule)
    this.persist()
  }

  updateRule(rule: Rule): void {
    const idx = this.rules.findIndex((r: Rule) => r.id === rule.id)
    if (idx >= 0) {
      this.rules[idx] = rule
      this.persist()
    }
  }

  toggleRule(id: string): void {
    const target = this.rules.find((r: Rule) => r.id === id)
    if (target) {
      target.enabled = !target.enabled
      this.persist()
    }
  }

  removeRule(id: string): void {
    this.rules = this.rules.filter((r: Rule) => r.id !== id)
    this.persist()
  }

  setEnv(env: EnvContext): void {
    this.env = env
    this.store.saveEnv(env)
  }

  private persist(): void {
    this.store.saveRules(this.rules)
    this.store.saveEnv(this.env)
    if (this.deviceStates) {
      this.store.saveDevices(this.deviceStates)
    }
    this.store.saveRecords(this.records)
  }
}

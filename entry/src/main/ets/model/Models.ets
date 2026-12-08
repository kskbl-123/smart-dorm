// 数据模型定义：设备、环境、条件、规则与执行记录

/** 可控制的四类设备 */
export enum DeviceType {
  LIGHT = 'LIGHT',              // 照明灯
  AIR_CONDITIONER = 'AIR_CONDITIONER', // 空调
  CURTAIN = 'CURTAIN',          // 窗帘
  FAN = 'FAN'                   // 风扇
}

/** 环境数据字段 */
export enum EnvField {
  TEMPERATURE = 'temperature',  // 室温，单位 ℃
  LIGHT = 'light',              // 光照强度，单位 lux
  AIR = 'air'                   // 空气质量指数，0-100，数值越大越差
}

/** 条件比较运算符 */
export enum Operator {
  GT = 'GT',   // 大于
  LT = 'LT',   // 小于
  EQ = 'EQ'    // 等于
}

/** 设备运行状态 */
export interface DeviceState {
  type: DeviceType
  power: boolean
  level: number // 空调温度设定、风扇档位等；灯/窗帘不使用时取 0
}

/** 规则触发条件 */
export interface Condition {
  field: EnvField
  operator: Operator
  threshold: number
}

/** 规则动作：对某设备执行开关与档位 */
export interface RuleAction {
  device: DeviceType
  targetPower: boolean
  level: number
}

/** 规则内多条件的逻辑关系 */
export type Logic = 'AND' | 'OR'

/** 自动化规则 */
export interface Rule {
  id: string
  name: string
  enabled: boolean
  priority: number            // 数值越大优先级越高，冲突时优先生效
  logic: Logic
  conditions: Condition[]
  actions: RuleAction[]
  remark: string
}

/** 模拟环境输入 */
export interface EnvContext {
  temperature: number
  light: number
  air: number
}

/** 单条规则的执行记录 */
export interface RuleRecord {
  ruleId: string
  ruleName: string
  triggered: boolean
  conditionSnapshot: string
  actionsTaken: string[]
  order: number
  conflictNote: string
  timestamp: number
}

/** 一次引擎演练的完整结果 */
export interface EngineResult {
  deviceStates: Record<DeviceType, DeviceState>
  records: RuleRecord[]
  env: EnvContext
}

/** 设备展示名称映射 */
export const DEVICE_NAME: Record<DeviceType, string> = {
  [DeviceType.LIGHT]: '照明灯',
  [DeviceType.AIR_CONDITIONER]: '空调',
  [DeviceType.CURTAIN]: '窗帘',
  [DeviceType.FAN]: '风扇'
}

/** 环境字段展示名称映射 */
export const FIELD_NAME: Record<EnvField, string> = {
  [EnvField.TEMPERATURE]: '室温(℃)',
  [EnvField.LIGHT]: '光照(lux)',
  [EnvField.AIR]: '空气指数'
}

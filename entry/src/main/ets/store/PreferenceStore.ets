import { preferences } from '@kit.ArkData'
import { common } from '@kit.AbilityKit'
import { DeviceState, DeviceType, EnvContext, Rule, RuleRecord } from '../model/Models'

const STORE_NAME = 'smart_dorm_store'
const KEY_RULES = 'rules'
const KEY_ENV = 'env'
const KEY_DEVICES = 'devices'
const KEY_RECORDS = 'records'

/** 本地持久化封装：基于 Preferences 保存规则、环境、设备状态与执行记录 */
export class PreferenceStore {
  private pref: preferences.Preferences | null = null

  init(context: common.UIAbilityContext): void {
    try {
      this.pref = preferences.getPreferencesSync(context, { name: STORE_NAME })
    } catch (e) {
      this.pref = null
    }
  }

  private putJson(key: string, value: object): void {
    if (!this.pref) {
      return
    }
    try {
      this.pref.putSync(key, JSON.stringify(value))
    } catch (e) {
      // 写入失败不阻断主流程，下次进入时由内存数据兜底
    }
  }

  private getJson<T>(key: string, fallback: T): T {
    if (!this.pref) {
      return fallback
    }
    try {
      const raw = this.pref.getSync(key, '') as string
      if (!raw) {
        return fallback
      }
      return JSON.parse(raw) as T
    } catch (e) {
      return fallback
    }
  }

  saveRules(rules: Rule[]): void {
    this.putJson(KEY_RULES, rules)
  }

  loadRules(): Rule[] {
    return this.getJson<Rule[]>(KEY_RULES, [])
  }

  saveEnv(env: EnvContext): void {
    this.putJson(KEY_ENV, env)
  }

  loadEnv(): EnvContext {
    return this.getJson<EnvContext>(KEY_ENV, { temperature: 26, light: 300, air: 40 })
  }

  saveDevices(states: Record<DeviceType, DeviceState>): void {
    this.putJson(KEY_DEVICES, states)
  }

  loadDevices(): Record<DeviceType, DeviceState> | null {
    return this.getJson<Record<DeviceType, DeviceState> | null>(KEY_DEVICES, null)
  }

  saveRecords(records: RuleRecord[]): void {
    this.putJson(KEY_RECORDS, records)
  }

  loadRecords(): RuleRecord[] {
    return this.getJson<RuleRecord[]>(KEY_RECORDS, [])
  }
}

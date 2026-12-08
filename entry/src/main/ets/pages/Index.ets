import { router } from '@kit.ArkUI'
import { common } from '@kit.AbilityKit'
import { DormViewModel } from '../viewmodel/DormViewModel'
import {
  DEVICE_NAME, DeviceState, DeviceType, EnvContext, Rule, RuleRecord
} from '../model/Models'

@Entry
@Component
struct Index {
  @State viewModel: DormViewModel = new DormViewModel()
  @State rules: Rule[] = []
  @State env: EnvContext = { temperature: 30, light: 300, air: 70 }
  @State devices: Record<DeviceType, DeviceState> | null = null
  @State records: RuleRecord[] = []

  aboutToAppear(): void {
    const context = getContext(this) as common.UIAbilityContext
    this.viewModel.init(context)
    this.viewModel.simulate()
    this.refresh()
  }

  private refresh(): void {
    this.rules = this.viewModel.rules.slice()
    this.env = {
      temperature: this.viewModel.env.temperature,
      light: this.viewModel.env.light,
      air: this.viewModel.env.air
    }
    this.devices = this.viewModel.deviceStates ?
      JSON.parse(JSON.stringify(this.viewModel.deviceStates)) : null
    this.records = this.viewModel.records.slice()
  }

  private runSimulate(): void {
    this.viewModel.setEnv(this.env)
    this.viewModel.simulate()
    this.refresh()
  }

  private toggleRule(id: string): void {
    this.viewModel.toggleRule(id)
    this.refresh()
  }

  private removeRule(id: string): void {
    this.viewModel.removeRule(id)
    this.refresh()
  }

  private deviceState(t: DeviceType): DeviceState | null {
    return this.devices ? this.devices[t] : null
  }

  private deviceOn(t: DeviceType): boolean {
    const st = this.deviceState(t)
    return st != null && st.power
  }

  private deviceText(t: DeviceType): string {
    const st = this.deviceState(t)
    if (st && st.power) {
      return st.level > 0 ? `开启 · 档位${st.level}` : '开启'
    }
    return '关闭'
  }

  private deviceList(): DeviceType[] {
    return [DeviceType.LIGHT, DeviceType.AIR_CONDITIONER, DeviceType.CURTAIN, DeviceType.FAN]
  }

  build() {
    Scroll() {
      Column({ space: 12 }) {
        Text('联动实验室 · 智能宿舍自动化')
          .fontSize(20).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center)

        // 环境模拟区
        Column({ space: 8 }) {
          Text('模拟环境').fontSize(15).fontWeight(FontWeight.Medium).width('100%')
          Row() {
            Text(`室温 ${this.env.temperature.toFixed(0)}℃`).width('40%')
            Slider({ min: 10, max: 35, value: this.env.temperature, step: 1 })
              .onChange((v: number) => { this.env.temperature = v })
          }
          Row() {
            Text(`光照 ${this.env.light.toFixed(0)}lux`).width('40%')
            Slider({ min: 0, max: 1000, value: this.env.light, step: 10 })
              .onChange((v: number) => { this.env.light = v })
          }
          Row() {
            Text(`空气 ${this.env.air.toFixed(0)}`).width('40%')
            Slider({ min: 0, max: 100, value: this.env.air, step: 1 })
              .onChange((v: number) => { this.env.air = v })
          }
          Button('开始演练').width('100%').onClick(() => this.runSimulate())
        }.padding(12).borderRadius(12).backgroundColor('#F5F7FA')

        // 设备状态区
        Column({ space: 8 }) {
          Text('设备状态').fontSize(15).fontWeight(FontWeight.Medium).width('100%')
          ForEach(this.deviceList(), (t: DeviceType) => {
            Row() {
              Text(DEVICE_NAME[t]).width('30%')
              Text(this.deviceText(t))
                .fontColor(this.deviceOn(t) ? '#1664FF' : '#666')
              Blank()
            }.padding(10).width('100%').backgroundColor('#FFFFFF').borderRadius(8)
          })
        }.padding(12).borderRadius(12).backgroundColor('#F5F7FA')

        // 规则区
        Column({ space: 8 }) {
          Row() {
            Text('自动化规则').fontSize(15).fontWeight(FontWeight.Medium)
            Blank()
            Button('新增规则').fontSize(12).onClick(() => router.pushUrl({ url: 'pages/RuleEdit' }))
          }.width('100%')
          ForEach(this.rules, (rule: Rule) => {
            Column({ space: 4 }) {
              Row() {
                Text(rule.name).fontWeight(FontWeight.Medium).layoutWeight(1)
                Toggle({ type: ToggleType.Switch, isOn: rule.enabled })
                  .onChange(() => this.toggleRule(rule.id))
              }.width('100%')
              Text(`优先级 ${rule.priority} · ${rule.conditions.map(c =>
                `${c.field} ${c.operator} ${c.threshold}`).join(` ${rule.logic} `)}`)
                .fontSize(12).fontColor('#666')
              Row() {
                Button('编辑').fontSize(12).onClick(() =>
                  router.pushUrl({ url: 'pages/RuleEdit', params: { id: rule.id } }))
                Button('删除').fontSize(12).fontColor('#D03A3A')
                  .onClick(() => this.removeRule(rule.id))
              }.width('100%').justifyContent(FlexAlign.Start)
            }.padding(10).width('100%').backgroundColor('#FFFFFF').borderRadius(8)
          })
        }.padding(12).borderRadius(12).backgroundColor('#F5F7FA')

        // 执行日志区
        Column({ space: 8 }) {
          Text('执行记录').fontSize(15).fontWeight(FontWeight.Medium).width('100%')
          ForEach(this.records, (rec: RuleRecord) => {
            Column({ space: 2 }) {
              Row() {
                Text(rec.ruleName).layoutWeight(1)
                Text(rec.triggered ? '已触发' : '未触发')
                  .fontColor(rec.triggered ? '#1664FF' : '#999')
              }.width('100%')
              Text(rec.actionsTaken.length > 0 ? `动作：${rec.actionsTaken.join('、')}` : '无动作')
                .fontSize(12).fontColor('#666')
              if (rec.conflictNote.length > 0) {
                Text(rec.conflictNote).fontSize(12).fontColor('#D03A3A')
              }
            }.padding(10).width('100%').backgroundColor('#FFFFFF').borderRadius(8)
          })
        }.padding(12).borderRadius(12).backgroundColor('#F5F7FA')
      }.padding(16)
    }.width('100%').height('100%')
  }
}

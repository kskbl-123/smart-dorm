import { router } from '@kit.ArkUI'
import { common } from '@kit.AbilityKit'
import { DormViewModel } from '../viewmodel/DormViewModel'
import {
  Condition, DeviceType, EnvField, Operator, Rule, RuleAction
} from '../model/Models'

@Entry
@Component
struct RuleEdit {
  @State viewModel: DormViewModel = new DormViewModel()
  @State editId: string = ''
  @State name: string = ''
  @State priority: string = '10'
  @State field1: number = 0
  @State op1: number = 0
  @State threshold1: string = '28'
  @State hasSecond: boolean = false
  @State field2: number = 0
  @State op2: number = 0
  @State threshold2: string = '60'
  @State device: number = 0
  @State targetOn: boolean = true
  @State level: string = '1'

  private fields: EnvField[] = [EnvField.TEMPERATURE, EnvField.LIGHT, EnvField.AIR]
  private ops: Operator[] = [Operator.GT, Operator.LT, Operator.EQ]
  private devices: DeviceType[] = [DeviceType.LIGHT, DeviceType.AIR_CONDITIONER,
    DeviceType.CURTAIN, DeviceType.FAN]

  private fieldOptions: SelectOption[] = this.fields.map((f: EnvField): SelectOption => ({ value: f }))
  private opOptions: SelectOption[] = this.ops.map((o: Operator): SelectOption => ({ value: o }))
  private deviceOptions: SelectOption[] = this.devices.map((d: DeviceType): SelectOption => ({ value: d }))
  private onOffOptions: SelectOption[] = [{ value: '开' }, { value: '关' }]

  aboutToAppear(): void {
    const context = getContext(this) as common.UIAbilityContext
    this.viewModel.init(context)
    const params = router.getParams() as Record<string, string>
    if (params && params.id) {
      this.editId = params.id
      const target = this.viewModel.rules.find((r: Rule) => r.id === params.id)
      if (target) {
        this.name = target.name
        this.priority = `${target.priority}`
        const c1 = target.conditions[0]
        if (c1) {
          this.field1 = this.fields.indexOf(c1.field)
          this.op1 = this.ops.indexOf(c1.operator)
          this.threshold1 = `${c1.threshold}`
        }
        if (target.conditions.length > 1) {
          this.hasSecond = true
          const c2 = target.conditions[1]
          this.field2 = this.fields.indexOf(c2.field)
          this.op2 = this.ops.indexOf(c2.operator)
          this.threshold2 = `${c2.threshold}`
        }
        const a1 = target.actions[0]
        if (a1) {
          this.device = this.devices.indexOf(a1.device)
          this.targetOn = a1.targetPower
          this.level = `${a1.level}`
        }
      }
    }
  }

  private buildConditions(): Condition[] {
    const list: Condition[] = [{
      field: this.fields[this.field1],
      operator: this.ops[this.op1],
      threshold: Number(this.threshold1)
    }]
    if (this.hasSecond) {
      list.push({
        field: this.fields[this.field2],
        operator: this.ops[this.op2],
        threshold: Number(this.threshold2)
      })
    }
    return list
  }

  private buildAction(): RuleAction {
    return {
      device: this.devices[this.device],
      targetPower: this.targetOn,
      level: Number(this.level)
    }
  }

  private save(): void {
    const rule: Rule = {
      id: this.editId,
      name: this.name,
      enabled: true,
      priority: Number(this.priority),
      logic: 'AND',
      conditions: this.buildConditions(),
      actions: [this.buildAction()],
      remark: ''
    }
    if (this.editId) {
      this.viewModel.updateRule(rule)
    } else {
      this.viewModel.addRule(rule)
    }
    router.back()
  }

  build() {
    Scroll() {
      Column({ space: 12 }) {
        Text(this.editId ? '编辑规则' : '新增规则').fontSize(20).fontWeight(FontWeight.Bold)
        TextInput({ placeholder: '规则名称', text: this.name })
          .onChange((v: string) => { this.name = v })
        TextInput({ placeholder: '优先级（数值越大越高）', text: this.priority })
          .onChange((v: string) => { this.priority = v })

        Text('条件一').fontWeight(FontWeight.Medium)
        Row() {
          Select(this.fieldOptions)
            .selected(this.field1).onSelect((i: number) => { this.field1 = i })
          Select(this.opOptions)
            .selected(this.op1).onSelect((i: number) => { this.op1 = i })
          TextInput({ placeholder: '阈值', text: this.threshold1 })
            .layoutWeight(1).onChange((v: string) => { this.threshold1 = v })
        }

        Row() {
          Checkbox().select(this.hasSecond)
            .onChange((v: boolean) => { this.hasSecond = v })
          Text('添加第二个条件（AND）')
        }
        if (this.hasSecond) {
          Row() {
            Select(this.fieldOptions)
              .selected(this.field2).onSelect((i: number) => { this.field2 = i })
            Select(this.opOptions)
              .selected(this.op2).onSelect((i: number) => { this.op2 = i })
            TextInput({ placeholder: '阈值', text: this.threshold2 })
              .layoutWeight(1).onChange((v: string) => { this.threshold2 = v })
          }
        }

        Text('动作').fontWeight(FontWeight.Medium)
        Row() {
          Select(this.deviceOptions)
            .selected(this.device).onSelect((i: number) => { this.device = i })
          Select(this.onOffOptions)
            .selected(this.targetOn ? 0 : 1)
            .onSelect((i: number) => { this.targetOn = i === 0 })
          TextInput({ placeholder: '档位', text: this.level })
            .layoutWeight(1).onChange((v: string) => { this.level = v })
        }

        Button('保存规则').width('100%').onClick(() => this.save())
        Button('返回').width('100%').backgroundColor('#EEEEEE')
          .onClick(() => router.back())
      }.padding(16)
    }.width('100%').height('100%')
  }
}

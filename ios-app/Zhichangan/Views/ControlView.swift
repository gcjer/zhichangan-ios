import SwiftUI

struct ControlView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showAllCommands = false

    var body: some View {
        ZStack {
            DS.canvas.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    pinCard
                    acButton
                    quickGrid
                    allCommandsButton
                    executionCard
                    logsCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
        }
        .sheet(isPresented: $showAllCommands) {
            AllCommandsView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("控车")
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(DS.ink)
            Text(model.selectedCar.map { "\($0.displayName) · \($0.plateNumber)" } ?? "请先选择车辆")
                .font(.system(size: 13))
                .foregroundColor(DS.muted)
        }
        .padding(.bottom, 2)
    }

    private var pinCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "key.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(DS.accent)
                .frame(width: 40, height: 40)
                .background(DS.fillBlue)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text("控车码")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(DS.ink)
                Text(model.pinReady ? "已加密保存在本机钥匙串" : "尚未设置，首次控车时输入")
                    .font(.system(size: 12))
                    .foregroundColor(DS.muted)
            }
            Spacer()
            if model.pinReady {
                Button {
                    model.clearSavedPin()
                } label: {
                    Text("清除")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(DS.danger)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(DS.dangerSoft)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            Button {
                model.requestPinSheet()
            } label: {
                Text(model.pinReady ? "修改" : "设置")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(DS.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(DS.fillBlue)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .cardStyle(padding: 14)
    }

    private var acButton: some View {
        Button {
            model.openACSheet()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "snowflake")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(DS.accent)
                    .frame(width: 40, height: 40)
                    .background(DS.fillBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text("空调控制")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(DS.ink)
                    Text(model.status?.airOff == false ? "当前开启 · 设定 \(model.acTemp)°C · \(model.acWind) 档" : "当前已关闭 · 点击设置温度与风量")
                        .font(.system(size: 12))
                        .foregroundColor(DS.muted)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(DS.faint)
            }
            .cardStyle(padding: 14)
        }
        .buttonStyle(.plain)
    }

    private var quickGrid: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("快捷控制")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(DS.ink)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(CommandCatalog.quick) { command in
                    Button {
                        model.triggerControl(command.cmd, label: command.label, extras: command.extras)
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: CommandCatalog.icon(command.cmd))
                                .font(.system(size: 21, weight: .semibold))
                                .foregroundColor(command.cmd == "LockDoor" ? .white : DS.ink)
                                .frame(height: 24)
                            Text(command.label)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(command.cmd == "LockDoor" ? .white : DS.ink)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(command.cmd == "LockDoor" ? DS.accent : DS.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(model.controlBusy)
                }
            }
        }
    }

    private var allCommandsButton: some View {
        Button {
            showAllCommands = true
        } label: {
            HStack {
                Image(systemName: "square.grid.2x2.fill")
                    .foregroundColor(DS.accent)
                Text("全部指令")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(DS.ink)
                Spacer()
                Text("\(CommandCatalog.all.count) 项")
                    .font(.system(size: 13))
                    .foregroundColor(DS.muted)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(DS.faint)
            }
            .cardStyle(padding: 14)
        }
        .buttonStyle(.plain)
    }

    private var executionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("执行状态")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(DS.ink)
            HStack(spacing: 10) {
                Circle()
                    .fill(levelColor)
                    .frame(width: 9, height: 9)
                Text(model.controlStatusText)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(DS.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                if model.controlBusy {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: DS.accent))
                        .scaleEffect(0.8)
                }
            }
            .cardStyle(padding: 14)
        }
    }

    private var levelColor: Color {
        switch model.controlLevel {
        case .neutral: return DS.faint
        case .pending: return DS.warning
        case .success: return DS.success
        case .error: return DS.danger
        }
    }

    private var logsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("操作日志")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(DS.ink)
                Spacer()
                if !model.logs.isEmpty {
                    Text("最近 \(min(model.logs.count, 20)) 条")
                        .font(.system(size: 12))
                        .foregroundColor(DS.muted)
                }
            }
            if model.logs.isEmpty {
                Text("暂无操作记录")
                    .font(.system(size: 14))
                    .foregroundColor(DS.muted)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
                    .background(DS.card)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(model.logs.prefix(20).enumerated()), id: \.element.id) { index, log in
                        if index > 0 { Hairline() }
                        HStack(spacing: 10) {
                            Circle()
                                .fill(logColor(log.level))
                                .frame(width: 7, height: 7)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(log.label)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(DS.ink)
                                Text(log.detail)
                                    .font(.system(size: 12))
                                    .foregroundColor(DS.muted)
                                    .lineLimit(2)
                            }
                            Spacer()
                            Text(log.date.formatted(date: .omitted, time: .shortened))
                                .font(.system(size: 11))
                                .foregroundColor(DS.faint)
                        }
                        .padding(.vertical, 10)
                    }
                }
                .padding(.horizontal, 14)
                .background(DS.card)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
        }
    }

    private func logColor(_ level: ControlLevel) -> Color {
        switch level {
        case .neutral: return DS.faint
        case .pending: return DS.warning
        case .success: return DS.success
        case .error: return DS.danger
        }
    }
}

struct AllCommandsView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            DS.canvas.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("全部指令")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(DS.ink)
                            Text("点击指令后将使用已保存控车码下发")
                                .font(.system(size: 12))
                                .foregroundColor(DS.muted)
                        }
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(DS.muted)
                                .frame(width: 34, height: 34)
                                .background(DS.cardAlt)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 12)

                    ForEach(CommandCatalog.groups) { group in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(group.id)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(DS.muted)
                            VStack(spacing: 0) {
                                ForEach(Array(group.commands.enumerated()), id: \.element.id) { index, command in
                                    if index > 0 { Hairline() }
                                    Button {
                                        model.triggerControl(command.cmd, label: command.label, extras: command.extras)
                                        dismiss()
                                    } label: {
                                        HStack(spacing: 12) {
                                            Image(systemName: CommandCatalog.icon(command.cmd))
                                                .font(.system(size: 15, weight: .medium))
                                                .foregroundColor(DS.accent)
                                                .frame(width: 30, height: 30)
                                                .background(DS.fillBlue)
                                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(command.label)
                                                    .font(.system(size: 15, weight: .medium))
                                                    .foregroundColor(DS.ink)
                                                Text(command.cmd)
                                                    .font(.system(size: 11))
                                                    .foregroundColor(DS.faint)
                                            }
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundColor(DS.faint)
                                        }
                                        .padding(.vertical, 9)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 14)
                            .background(DS.card)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
        }
    }
}

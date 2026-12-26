import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ZStack {
            if model.isLoggedIn {
                MainTabsView()
            } else {
                LoginView()
            }
            if let message = model.toastMessage {
                VStack {
                    Spacer()
                    ToastOverlay(message: message)
                }
                .animation(.easeInOut(duration: 0.2), value: model.toastMessage)
                .allowsHitTesting(false)
            }
        }
        .sheet(isPresented: pinBinding) {
            PinSheet()
                .presentationDetents([.fraction(0.82)])
                .presentationDragIndicator(.hidden)
                .interactiveDismissDisabled(false)
        }
        .sheet(isPresented: acBinding) {
            ACSheet()
                .presentationDetents([.height(520)])
                .presentationDragIndicator(.hidden)
        }
        .sheet(isPresented: securityBinding) {
            SecuritySheet()
                .presentationDetents([.height(430)])
                .presentationDragIndicator(.hidden)
        }
        .task(id: model.isLoggedIn) {
            guard model.isLoggedIn else { return }
            while !Task.isCancelled {
                do {
                    try await Task.sleep(nanoseconds: 30_000_000_000)
                } catch {
                    break
                }
                if model.selectedTab == 0 {
                    await model.autoRefreshStatus()
                }
            }
        }
    }

    private var pinBinding: Binding<Bool> {
        Binding(
            get: { model.showPinSheet },
            set: { newValue in
                if !newValue { model.dismissPinSheet() }
            }
        )
    }

    private var acBinding: Binding<Bool> {
        Binding(
            get: { model.showACSheet },
            set: { newValue in
                if !newValue { model.dismissACSheet() }
            }
        )
    }

    private var securityBinding: Binding<Bool> {
        Binding(
            get: { model.showSecuritySheet },
            set: { newValue in
                if !newValue { model.dismissSecuritySheet() }
            }
        )
    }
}

struct MainTabsView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        TabView(selection: $model.selectedTab) {
            HomeView()
                .tabItem {
                    Label("车辆", systemImage: "car.fill")
                }
                .tag(0)
            ControlView()
                .tabItem {
                    Label("控车", systemImage: "slider.horizontal.3")
                }
                .tag(1)
            StatusView()
                .tabItem {
                    Label("车况", systemImage: "waveform.path.ecg")
                }
                .tag(2)
            ProfileView()
                .tabItem {
                    Label("我的", systemImage: "person.fill")
                }
                .tag(3)
        }
        .tint(DS.accent)
    }
}

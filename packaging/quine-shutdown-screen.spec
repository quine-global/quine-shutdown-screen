# Built by quine-global/app-build (kind noarch): installs straight from the
# checkout, nothing to compile (no %%prep/%%build).

Name:           quine-shutdown-screen
Version:        %{version_}
Release:        %{release_}%{?dist}
Summary:        Dims the screen with a spinner while shutting down, restarting or logging out
License:        Apache-2.0
URL:            https://forge.in.quineglobal.com/quine-global/quine-shutdown-screen
BuildArch:      noarch
BuildRequires:  systemd-rpm-macros

# The helper and its screen: Fedora's PyQt6, on Fedora's Qt, and Plasma's
# layer-shell QML module (org.kde.layershell).
Requires:       python3
Requires:       python3-pyqt6
Requires:       layer-shell-qt
# What it watches and talks to: busctl monitor, plasma-shutdown
# (org.kde.Shutdown), KWin's scripting.
Requires:       systemd
Requires:       plasma-workspace
Requires:       kwin

%description
From Shut Down, Restart or Log Out until the session ends, every screen dims
and shows a spinner and what's happening while apps close. What apps ask
while closing ("Save changes?") comes up above the dim, and a cancelled
logout takes the screen away again.

%install
# %%license and %%doc read from the build directory, not the checkout.
cp -p %{srcdir}/LICENSE %{srcdir}/README.md .
install -D -m 0755 %{srcdir}/libexec/shutdown-screen %{buildroot}%{_libexecdir}/quine-linux/shutdown-screen
for f in ShutdownScreen.qml bring-up-prompts.js; do
  install -D -m 0644 %{srcdir}/qml/$f %{buildroot}%{_datadir}/quine-linux/shutdown-screen/$f
done
install -D -m 0644 %{srcdir}/systemd/quine-shutdown-screen.service \
  %{buildroot}%{_userunitdir}/quine-shutdown-screen.service
install -D -m 0644 /dev/stdin %{buildroot}%{_userpresetdir}/80-quine-shutdown-screen.preset <<'PRESET'
enable quine-shutdown-screen.service
PRESET

# For every user: %%systemd_user_post runs `systemctl --global preset`.
%post
%systemd_user_post quine-shutdown-screen.service

%preun
%systemd_user_preun quine-shutdown-screen.service

%postun
%systemd_user_postun quine-shutdown-screen.service

%files
%license LICENSE
%doc README.md
%dir %{_libexecdir}/quine-linux
%{_libexecdir}/quine-linux/shutdown-screen
%dir %{_datadir}/quine-linux
%{_datadir}/quine-linux/shutdown-screen/
%{_userunitdir}/quine-shutdown-screen.service
%{_userpresetdir}/80-quine-shutdown-screen.preset

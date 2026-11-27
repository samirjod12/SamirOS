/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */

import { useState } from 'react';
import {
  Cpu,
  Terminal,
  Folder,
  Globe,
  Settings,
  Activity,
  Network,
  Package,
  Download,
  HardDrive,
  ShieldCheck,
  Wifi,
  Volume2,
  BatteryCharging,
  Bluetooth,
  Sun,
  Power,
  AlertTriangle,
  CheckCircle2,
  Layers,
} from 'lucide-react';

type SectionTab = 'architecture' | 'pipeline' | 'desktop' | 'hardware';

interface PipelineStage {
  step: string;
  script: string;
  responsibility: string;
  runnerSupport: string;
}

const PIPELINE_STAGES: PipelineStage[] = [
  {
    step: '01',
    script: 'scripts/validate-config.sh',
    responsibility: 'Validates shell syntax, Openbox XML, Chromium policy JSON, and SVG icon XML.',
    runnerSupport: 'Verified locally & in CI',
  },
  {
    step: '02',
    script: 'scripts/build-branding.sh',
    responsibility: 'Scales assets/branding/samir-logo.png for Plymouth, Start button, LightDM, and About.',
    runnerSupport: 'Awaits user PNG (fallback active)',
  },
  {
    step: '03',
    script: 'scripts/build-kernel.sh',
    responsibility: 'Downloads Linux 6.12.19 LTS, verifies SHA256, merges Celeron 847 config, compiles bzImage.',
    runnerSupport: 'GitHub Actions Ubuntu Runner',
  },
  {
    step: '04',
    script: 'scripts/build-rootfs.sh',
    responsibility: 'Bootstraps Alpine v3.21 musl rootfs, installs Xorg/Openbox/Chromium/VA-API, compiles C/GTK3 tools.',
    runnerSupport: 'GitHub Actions Ubuntu Runner',
  },
  {
    step: '05',
    script: 'scripts/build-initramfs.sh',
    responsibility: 'Builds BusyBox live/persistence initramfs with SAMIROS_PERSIST overlay and Plymouth OLED splash.',
    runnerSupport: 'GitHub Actions Ubuntu Runner',
  },
  {
    step: '06',
    script: 'scripts/build-iso.sh',
    responsibility: 'Produces hybrid Legacy BIOS + UEFI bootable SamirOS.iso and SHA256/SHA512 checksums.',
    runnerSupport: 'GitHub Actions Ubuntu Runner',
  },
  {
    step: '07',
    script: 'tests/validate-iso.sh & tests/test-qemu-boot.sh',
    responsibility: 'Audits El Torito boot catalog, SquashFS, ELFs, and boots ISO in QEMU to log real RAM and uptime.',
    runnerSupport: 'GitHub Actions QEMU Runner',
  },
];

const SYSTEM_APPS = [
  { name: 'Samir Files', binary: 'pcmanfm', desc: 'Lightweight file manager styled with OLED black GTK3 and SamirOS-Mono icons.', Icon: Folder },
  { name: 'Samir Terminal', binary: 'lxterminal', desc: 'OLED black terminal emulator configured with JetBrains Mono.', Icon: Terminal },
  { name: 'Samir Browser', binary: 'samir-browser', desc: 'Chromium with runtime Sandy Bridge VA-API check, 2 GB RAM flags, and YouTube H.264 support.', Icon: Globe },
  { name: 'Samir Settings', binary: 'samir-settings', desc: 'Native C/GTK3 utility managing resolution, keyboard, mouse, Wi-Fi, Bluetooth, audio, power, updates, locale, and wallpaper.', Icon: Settings },
  { name: 'Samir Monitor', binary: 'samir-monitor', desc: 'Real-time /proc/meminfo, /proc/stat, statvfs, and RSS process monitor.', Icon: Activity },
  { name: 'Samir Network', binary: 'samir-network', desc: 'Native C/GTK3 Wi-Fi scanner and connection manager using nmcli.', Icon: Network },
  { name: 'Samir Software', binary: 'samir-software', desc: 'Native C/GTK3 package manager wrapping Alpine apk search, install, remove, and upgrade.', Icon: Package },
  { name: 'Samir Installer', binary: 'samir-installer', desc: 'GPT BIOS+UEFI disk installer with mandatory destructive format warning dialog.', Icon: Download },
];

export default function App() {
  const [activeTab, setActiveTab] = useState<SectionTab>('architecture');

  return (
    <div className="min-h-screen bg-black text-white flex flex-col">
      {/* 3-Zone Top Bar Contract */}
      <header className="border-b border-neutral-800 px-6 lg:px-10 h-16 flex items-center justify-between gap-8">
        <a href="#top" className="text-base font-semibold tracking-tight text-white whitespace-nowrap shrink-0">
          SamirOS
        </a>

        <nav className="hidden md:flex items-center gap-6 text-sm text-neutral-400">
          <button
            type="button"
            onClick={() => setActiveTab('architecture')}
            className={`whitespace-nowrap shrink-0 transition-colors cursor-pointer ${
              activeTab === 'architecture' ? 'text-white underline underline-offset-8' : 'hover:text-white'
            }`}
          >
            Architecture
          </button>
          <button
            type="button"
            onClick={() => setActiveTab('desktop')}
            className={`whitespace-nowrap shrink-0 transition-colors cursor-pointer ${
              activeTab === 'desktop' ? 'text-white underline underline-offset-8' : 'hover:text-white'
            }`}
          >
            Desktop & Apps
          </button>
          <button
            type="button"
            onClick={() => setActiveTab('pipeline')}
            className={`whitespace-nowrap shrink-0 transition-colors cursor-pointer ${
              activeTab === 'pipeline' ? 'text-white underline underline-offset-8' : 'hover:text-white'
            }`}
          >
            ISO Build Pipeline
          </button>
          <button
            type="button"
            onClick={() => setActiveTab('hardware')}
            className={`whitespace-nowrap shrink-0 transition-colors cursor-pointer ${
              activeTab === 'hardware' ? 'text-white underline underline-offset-8' : 'hover:text-white'
            }`}
          >
            Hardware & Benchmarks
          </button>
        </nav>

        <div className="shrink-0">
          <button
            type="button"
            onClick={() => setActiveTab('pipeline')}
            className="px-4 py-2 text-xs font-medium bg-white text-black rounded hover:bg-neutral-200 transition-colors whitespace-nowrap shrink-0 cursor-pointer"
          >
            View CI Workflow
          </button>
        </div>
      </header>

      {/* Mobile tab strip */}
      <div className="flex md:hidden border-b border-neutral-800 px-4 py-2 gap-2 overflow-x-auto">
        {(['architecture', 'desktop', 'pipeline', 'hardware'] as SectionTab[]).map((tab) => (
          <button
            key={tab}
            type="button"
            onClick={() => setActiveTab(tab)}
            className={`px-3 py-1.5 text-xs rounded whitespace-nowrap shrink-0 ${
              activeTab === tab ? 'bg-neutral-900 text-white border border-neutral-700' : 'text-neutral-400'
            }`}
          >
            {tab === 'architecture' && 'Architecture'}
            {tab === 'desktop' && 'Desktop & Apps'}
            {tab === 'pipeline' && 'ISO Build Pipeline'}
            {tab === 'hardware' && 'Hardware'}
          </button>
        ))}
      </div>

      <main className="flex-1 w-full max-w-6xl mx-auto px-6 lg:px-10 py-10 space-y-10">
        {/* Honest scope notice */}
        <section className="border border-neutral-800 rounded-md p-6 bg-neutral-950 flex flex-col gap-3">
          <div className="flex items-center gap-2 text-xs text-neutral-400">
            <span>Repository Documentation Portal</span>
            <span aria-hidden="true">·</span>
            <span>x86_64 Linux Distribution</span>
            <span aria-hidden="true">·</span>
            <span>Not a Browser OS Simulation</span>
          </div>
          <h1 className="text-2xl lg:text-4xl font-semibold tracking-tight text-white max-w-3xl text-balance">
            SamirOS Linux Distribution & Automated ISO Build Pipeline
          </h1>
          <p className="text-sm lg:text-base text-neutral-300 max-w-3xl leading-relaxed">
            This repository contains the complete Linux 6.12 LTS kernel configuration, Alpine v3.21 root filesystem builder,
            BusyBox live/persistence initramfs, Plymouth OLED boot splash, Openbox desktop, native C/GTK3 utilities,
            Chromium VA-API integration, and GitHub Actions ISO workflows.
          </p>
        </section>

        {/* Logo & Physical Hardware Transparency Notice */}
        <section className="grid grid-cols-1 md:grid-cols-2 gap-6">
          <div className="border border-neutral-800 rounded-md p-5 flex items-start gap-4">
            <img
              src="/assets/aistudio/Futuristic_White_S_Orbit_Emblem_be510b35.png"
              alt="SamirOS Official Logo"
              className="w-11 h-8 object-contain shrink-0 mt-0.5"
            />
            <div className="space-y-1.5">
              <h2 className="text-sm font-semibold text-white">Official Branding & Wallpaper Active</h2>
              <p className="text-xs text-neutral-400 leading-relaxed">
                Official emblem committed to <code className="text-white">assets/branding/samir-logo.png</code> and
                1080p landscape wallpaper committed to <code className="text-white">assets/branding/samir-wallpaper.jpg</code>.
                Scaled by <code className="text-white">scripts/build-branding.sh</code> for Plymouth, LightDM, Start Menu, Desktop, and About.
              </p>
            </div>
          </div>

          <div className="border border-neutral-800 rounded-md p-5 flex items-start gap-4">
            <CheckCircle2 className="w-5 h-5 text-white shrink-0 mt-0.5" strokeWidth={1.5} />
            <div className="space-y-1.5">
              <h2 className="text-sm font-semibold text-white">Verification Boundary</h2>
              <p className="text-xs text-neutral-400 leading-relaxed">
                GitHub Actions compiles the real kernel, rootfs, and hybrid BIOS/UEFI <code className="text-white">SamirOS.iso</code>{' '}
                and measures idle RAM inside QEMU. Physical testing on Intel Celeron 847 hardware must be performed via USB boot.
              </p>
            </div>
          </div>
        </section>

        {activeTab === 'architecture' && (
          <section className="space-y-6">
            <div className="border-b border-neutral-800 pb-3">
              <h2 className="text-lg font-semibold text-white">01. Core System Architecture</h2>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
              <div className="border border-neutral-800 rounded-md p-5 space-y-2">
                <Cpu className="w-5 h-5 text-white" strokeWidth={1.5} />
                <h3 className="text-sm font-semibold text-white">Custom Linux 6.12 LTS Kernel</h3>
                <p className="text-xs text-neutral-400 leading-relaxed">
                  Compiled from kernel.org source via <code className="text-neutral-200">scripts/build-kernel.sh</code>.
                  Includes Intel <code className="text-neutral-200">i915</code>, HD Audio, Wi-Fi firmware, ZRAM, SquashFS/OverlayFS,
                  AppArmor, Seccomp, and User Namespaces.
                </p>
              </div>

              <div className="border border-neutral-800 rounded-md p-5 space-y-2">
                <Layers className="w-5 h-5 text-white" strokeWidth={1.5} />
                <h3 className="text-sm font-semibold text-white">Alpine v3.21 + BusyBox + OpenRC</h3>
                <p className="text-xs text-neutral-400 leading-relaxed">
                  Selected for minimal idle footprint (~100 MB target), deterministic OpenRC service startup, musl libc
                  efficiency, and maintained Chromium + Mesa + VA-API packages.
                </p>
              </div>

              <div className="border border-neutral-800 rounded-md p-5 space-y-2">
                <ShieldCheck className="w-5 h-5 text-white" strokeWidth={1.5} />
                <h3 className="text-sm font-semibold text-white">Security & Storage</h3>
                <p className="text-xs text-neutral-400 leading-relaxed">
                  Non-root daily user (<code className="text-neutral-200">samir</code>), <code className="text-neutral-200">doas</code>{' '}
                  least-privilege rules, default-deny inbound <code className="text-neutral-200">nftables</code> firewall,
                  and Chromium sandboxing intact.
                </p>
              </div>
            </div>
          </section>
        )}

        {activeTab === 'desktop' && (
          <section className="space-y-8">
            <div className="border-b border-neutral-800 pb-3">
              <h2 className="text-lg font-semibold text-white">02. SamirOS Desktop, System Tray & Native C/GTK3 Apps</h2>
            </div>

            <div className="border border-neutral-800 rounded-md p-5 space-y-4">
              <div className="flex flex-wrap items-center justify-between gap-4">
                <div>
                  <h3 className="text-sm font-semibold text-white">OLED Black Taskbar & Monochrome Icon Language</h3>
                  <p className="text-xs text-neutral-400 mt-1">
                    Openbox + tint2 + jgmenu + dunst + <code className="text-neutral-200">SamirOS-Mono</code> XDG SVG icon theme (stroke-width 1.5, zero gradients).
                  </p>
                </div>
                <div className="flex items-center gap-4 px-4 py-2 border border-neutral-800 rounded bg-black">
                  <Wifi className="w-4 h-4 text-white" strokeWidth={1.5} />
                  <Bluetooth className="w-4 h-4 text-white" strokeWidth={1.5} />
                  <Volume2 className="w-4 h-4 text-white" strokeWidth={1.5} />
                  <Sun className="w-4 h-4 text-white" strokeWidth={1.5} />
                  <BatteryCharging className="w-4 h-4 text-white" strokeWidth={1.5} />
                  <Power className="w-4 h-4 text-white" strokeWidth={1.5} />
                </div>
              </div>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
              {SYSTEM_APPS.map(({ name, binary, desc, Icon }) => (
                <div key={name} className="border border-neutral-800 rounded-md p-4 space-y-2">
                  <div className="flex items-center justify-between">
                    <Icon className="w-4 h-4 text-white" strokeWidth={1.5} />
                    <code className="text-[11px] text-neutral-400">{binary}</code>
                  </div>
                  <h3 className="text-sm font-semibold text-white">{name}</h3>
                  <p className="text-xs text-neutral-400 leading-relaxed">{desc}</p>
                </div>
              ))}
            </div>
          </section>
        )}

        {activeTab === 'pipeline' && (
          <section className="space-y-6">
            <div className="border-b border-neutral-800 pb-3 flex flex-wrap items-center justify-between gap-4">
              <h2 className="text-lg font-semibold text-white">03. GitHub Actions Automated ISO Build Pipeline</h2>
              <span className="text-xs font-mono text-neutral-400">.github/workflows/build-samiros.yml</span>
            </div>

            <div className="border border-neutral-800 rounded-md overflow-hidden">
              <table className="w-full text-left border-collapse text-xs">
                <thead>
                  <tr className="border-b border-neutral-800 text-neutral-400">
                    <th className="py-3 px-4 font-medium">Stage</th>
                    <th className="py-3 px-4 font-medium">Script</th>
                    <th className="py-3 px-4 font-medium">Responsibility</th>
                    <th className="py-3 px-4 font-medium text-right">Environment</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-neutral-900">
                  {PIPELINE_STAGES.map((stage) => (
                    <tr key={stage.step} className="hover:bg-neutral-950">
                      <td className="py-3 px-4 font-mono text-white">{stage.step}</td>
                      <td className="py-3 px-4 font-mono text-neutral-200">{stage.script}</td>
                      <td className="py-3 px-4 text-neutral-400">{stage.responsibility}</td>
                      <td className="py-3 px-4 text-right text-neutral-300 whitespace-nowrap">{stage.runnerSupport}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>

            <div className="border border-neutral-800 rounded-md p-5 space-y-2">
              <h3 className="text-sm font-semibold text-white">Generated Workflow Artifacts</h3>
              <p className="text-xs text-neutral-400">
                Running <code className="text-white">Build SamirOS ISO</code> in GitHub Actions produces{' '}
                <code className="text-white">SamirOS.iso</code>, <code className="text-white">SamirOS-build-logs.zip</code>, and{' '}
                <code className="text-white">SamirOS-checksums.txt</code>. Pushing a <code className="text-white">v*</code> tag
                triggers <code className="text-white">.github/workflows/release-samiros.yml</code> to publish a verified GitHub Release.
              </p>
            </div>
          </section>
        )}

        {activeTab === 'hardware' && (
          <section className="space-y-6">
            <div className="border-b border-neutral-800 pb-3">
              <h2 className="text-lg font-semibold text-white">04. Target Hardware & Honest Benchmark Policy</h2>
            </div>

            <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
              <div className="border border-neutral-800 rounded-md p-5 space-y-3">
                <div className="flex items-center gap-2">
                  <HardDrive className="w-4 h-4 text-white" strokeWidth={1.5} />
                  <h3 className="text-sm font-semibold text-white">Primary Hardware Specification</h3>
                </div>
                <dl className="grid grid-cols-2 gap-y-2 text-xs">
                  <dt className="text-neutral-400">CPU</dt>
                  <dd className="text-white font-mono">Intel Celeron 847 @ 1.10 GHz</dd>
                  <dt className="text-neutral-400">Architecture</dt>
                  <dd className="text-white font-mono">x86_64</dd>
                  <dt className="text-neutral-400">RAM</dt>
                  <dd className="text-white font-mono">2048 MB + 1024 MB ZRAM (zstd)</dd>
                  <dt className="text-neutral-400">GPU / VA-API</dt>
                  <dd className="text-white font-mono">Sandy Bridge i915 + crocus + i965</dd>
                  <dt className="text-neutral-400">Display</dt>
                  <dd className="text-white font-mono">1366 x 768</dd>
                  <dt className="text-neutral-400">Boot Modes</dt>
                  <dd className="text-white font-mono">Legacy BIOS + UEFI + Live USB</dd>
                </dl>
              </div>

              <div className="border border-neutral-800 rounded-md p-5 space-y-3">
                <h3 className="text-sm font-semibold text-white">Sandy Bridge YouTube & Measurement Rules</h3>
                <p className="text-xs text-neutral-400 leading-relaxed">
                  Intel Sandy Bridge supports hardware decode for <strong className="text-white">H.264</strong> via{' '}
                  <code className="text-neutral-200">i965_drv_video.so</code>, not VP9 or AV1.{' '}
                  <code className="text-neutral-200">browser/samir-browser.sh</code> verifies{' '}
                  <code className="text-neutral-200">vainfo</code> at runtime before enabling VA-API flags and falls back cleanly
                  when running in VMs.
                </p>
                <p className="text-xs text-neutral-400 leading-relaxed">
                  No fabricated RAM or boot-time numbers are displayed here. Real idle RAM and boot timestamps are captured
                  on each CI run by <code className="text-neutral-200">tests/test-qemu-boot.sh</code> and must be confirmed
                  on physical Celeron 847 hardware after flashing <code className="text-neutral-200">SamirOS.iso</code>.
                </p>
              </div>
            </div>
          </section>
        )}
      </main>

      <footer className="border-t border-neutral-900 px-6 lg:px-10 py-5 text-xs text-neutral-500 flex flex-wrap items-center justify-between gap-4">
        <span>SamirOS Distribution Repository</span>
        <span className="font-mono">Target: x86_64 · BIOS / UEFI · OpenRC</span>
      </footer>
    </div>
  );
}

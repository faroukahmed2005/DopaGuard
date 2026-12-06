// DopaGuard design system — component props (documentation; mirrors the Flutter widgets).
import * as React from 'react';

export type ScoreLevel = 'healthy' | 'moderate' | 'risk';

export interface IconProps { name: string; weight?: 'regular' | 'fill' | 'bold'; size?: number; color?: string; label?: string; className?: string; }
export interface ButtonProps { variant?: 'primary' | 'secondary' | 'text'; size?: 'md' | 'sm'; icon?: string; iconRight?: string; fullWidth?: boolean; loading?: boolean; disabled?: boolean; type?: 'button' | 'submit'; onClick?: () => void; children?: React.ReactNode; }
export interface CardProps { title?: string; trailing?: React.ReactNode; variant?: 'default' | 'outlined' | 'raised'; onClick?: () => void; children?: React.ReactNode; }
export interface PriorityChipProps { level?: 'high' | 'medium' | 'low'; children?: React.ReactNode; }
export interface AppChipProps { name: string; initial?: string; color?: string; usage?: string; locked?: boolean; selected?: boolean; onClick?: () => void; }
export interface ScoreBadgeProps { level?: ScoreLevel; score?: number; children?: React.ReactNode; }
export interface SwitchProps { checked: boolean; onChange?: (next: boolean) => void; label?: string; description?: string; disabled?: boolean; ariaLabel?: string; }
export interface ProgressBarProps { value: number; max?: number; label?: string; valueLabel?: string; tone?: 'primary' | 'healthy' | 'moderate' | 'risk'; size?: 'md' | 'sm'; }
export interface FocusScoreCardProps { score: number; level?: ScoreLevel; yesterday?: number; avg3?: number; estimatedBy?: string; stats?: { value: string; label: string }[]; onClick?: () => void; }
export interface LockScreenProps { variant?: 'morning' | 'limit'; appName?: string; limit?: number; focusMode?: boolean; bypassLeft?: number; phase?: 'idle' | 'countdown'; seconds?: number; onPrimary?: () => void; onBypass?: () => void; onCancel?: () => void; children?: React.ReactNode; }
export type SurveyAnswer = 'useful' | 'mixed' | 'wasted';
export interface SurveySheetProps { apps: { app: string; time: string; value?: SurveyAnswer }[]; onAnswer?: (index: number, value: SurveyAnswer) => void; askHelping?: boolean; helping?: string; onHelping?: (v: string) => void; }
export interface PermissionCardProps { icon?: string; title: string; description: string; granted?: boolean; onGrant?: () => void; }
export interface TaskRowProps { title: string; time?: string; duration?: string; priority?: 'high' | 'medium' | 'low'; done?: boolean; onToggle?: (next: boolean) => void; }
export interface StatusBannerProps { variant?: 'baseline' | 'focus' | 'other'; day?: number; text?: string; icon?: string; }
export interface BottomNavProps { active?: 'home' | 'tasks' | 'challenges' | 'settings'; onChange?: (id: string) => void; items?: { id: string; label: string; icon: string }[]; }
export interface BottomSheetProps { open?: boolean; title?: string; description?: string; actions?: React.ReactNode[]; onClose?: () => void; inline?: boolean; children?: React.ReactNode; }
export interface DialogProps { open?: boolean; icon?: string; tone?: 'default' | 'risk'; title: string; body?: string; actions?: React.ReactNode[]; inline?: boolean; }
export interface NotificationProps { variant?: 'system' | 'banner'; title?: string; body?: string; time?: string; actions?: { label: string; onClick?: () => void }[]; icon?: string; actionLabel?: string; onAction?: () => void; }
export interface SkeletonProps { width?: number | string; height?: number | string; radius?: string; circle?: boolean; lines?: number; }
export interface SpinnerProps { size?: number; label?: string; }
export interface EmptyStateProps { icon?: string; title: string; body?: string; action?: React.ReactNode; }
export interface AppIconProps { size?: number; shape?: 'squircle' | 'circle'; bare?: boolean; }
export interface SplashScreenProps { markSize?: number; tagline?: string; loading?: boolean; }

export declare const Icon: React.FC<IconProps>;
export declare const Button: React.FC<ButtonProps>;
export declare const Card: React.FC<CardProps>;
export declare const PriorityChip: React.FC<PriorityChipProps>;
export declare const AppChip: React.FC<AppChipProps>;
export declare const ScoreBadge: React.FC<ScoreBadgeProps>;
export declare const Switch: React.FC<SwitchProps>;
export declare const ProgressBar: React.FC<ProgressBarProps>;
export declare const FocusScoreCard: React.FC<FocusScoreCardProps>;
export declare const BottomNav: React.FC<BottomNavProps>;
export declare const BottomSheet: React.FC<BottomSheetProps>;
export declare const Dialog: React.FC<DialogProps>;
export declare const Notification: React.FC<NotificationProps>;
export declare const Skeleton: React.FC<SkeletonProps>;
export declare const Spinner: React.FC<SpinnerProps>;
export declare const EmptyState: React.FC<EmptyStateProps>;
export declare const AppIcon: React.FC<AppIconProps>;
export declare const SplashScreen: React.FC<SplashScreenProps>;
export declare const LockScreen: React.FC<LockScreenProps>;
export declare const SurveySheet: React.FC<SurveySheetProps>;
export declare const PermissionCard: React.FC<PermissionCardProps>;
export declare const TaskRow: React.FC<TaskRowProps>;
export declare const StatusBanner: React.FC<StatusBannerProps>;
export declare const HEALTHY_FOCUS: 61;
/** From the rounded Focus Score: 61–100 healthy, 31–60 moderate, 0–30 risk. */
export declare function levelOf(score: number): ScoreLevel;

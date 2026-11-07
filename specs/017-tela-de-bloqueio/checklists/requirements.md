# Specification Quality Checklist: bloqueio, tempo sem uso e tampa

**Purpose**: Validate specification completeness and quality before proceeding to planning
**Created**: 2026-11-02 · **Revisado**: 2026-11-06
**Feature**: [spec.md](../spec.md)

## Content Quality

- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders
- [x] All mandatory sections completed

## Requirement Completeness

- [x] No [NEEDS CLARIFICATION] markers remain (as duas do rascunho foram respondidas pelo dono; P1 e P2 ficam em "Pro dono decidir")
- [x] Requirements are testable and unambiguous
- [x] Success criteria are measurable
- [x] Success criteria are technology-agnostic (no implementation details)
- [x] All acceptance scenarios are defined
- [x] Edge cases are identified
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

## Feature Readiness

- [x] All functional requirements have clear acceptance criteria
- [x] User scenarios cover primary flows
- [x] Feature meets measurable outcomes defined in Success Criteria
- [x] No implementation details leak into specification

## Notes

- O protocolo de bloqueio do Wayland, o PAM, o logind e o Hyprland aparecem como decisões do dono e restrições do projeto (o
  bloqueio do próprio shell, a senha do sistema, a regra do sistema pra tampa, a plataforma da constituição). O "como" fica nas
  sondagens B1 a B16.
- Parte da spec só se prova em hardware: a lista do dono, sem se dizer pronta sem ele (SC-012, P1).
- O agente de polkit, a outra metade da U5 no PLAN, fica numa spec própria.
- Pronta pro `/speckit-plan` depois da aprovação do dono e das respostas a P1 e P2.

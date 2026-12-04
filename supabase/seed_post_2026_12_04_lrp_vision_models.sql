-- Execute with an authorized database connection.
-- This idempotent UPSERT keeps the live Supabase feed aligned with the local Markdown post.
INSERT INTO public.posts (slug, title, date, summary, tags, category, content, published, language)
VALUES ('2026-12-04-lrp-vision-models', '설명 열지도도 검증 대상이다: LRP가 비전 모델에서 조용히 틀어질 때', '2026-12-04', 'Medium의 최신 LRP 구현 점검 글을 출발점으로, 비전 모델 설명값이 실제 근거가 되려면 무엇을 검증해야 하는지 정리한다.', ARRAY['AI','Explainable AI','XAI','LRP','Computer Vision','Model Validation'], 'AI/개발', $post$

![레이어를 거슬러 입력 픽셀로 흐르는 관련도 신호와, 중간에서 희미해지는 점선 경로를 보여주는 LRP 개념 일러스트](/images/posts/2026-12-04-lrp-vision-models.png)

## 오늘의 Medium 화두

최근 Medium에 올라온 Aray Karjauv의 [What LRP is and why it fails quietly when interpreting vision models](https://medium.com/%40karray/what-lrp-is-and-why-it-fails-quietly-when-interpreting-vision-models-edc4dc9ddfe5)는 모델이 예측한 이유를 보여 주는 열지도(heatmap)가, 구현 문제 때문에 **그럴듯하지만 틀린 그림**이 될 수 있다는 점을 짚는다. 글의 핵심 사례는 라이브러리가 특정 GELU 활성화 계층을 인식하지 못해, 의도한 LRP 규칙 대신 gradient 기반 동작으로 조용히 폴백할 수 있다는 것이다.

이 글은 Medium 원문의 구현 사례를 출발점으로 LRP의 원리와 실무 검증법을 정리한 독립 해설이다. 중요한 메시지는 단순하다. 설명을 생성했다는 사실만으로 모델을 이해했다고 결론 내리면 안 된다. 설명 파이프라인도 모델처럼 버전·규칙·검증 절차를 가져야 한다.

## LRP는 무엇을 계산하는가

Layer-wise Relevance Propagation(LRP)은 하나의 예측 점수를 입력 특징으로 거꾸로 분배한다. 예를 들어 분류기가 이미지에서 “새”라고 판단했을 때, LRP는 마지막 출력의 관련도(relevance)를 이전 층으로 전달해 각 픽셀이 그 판단에 얼마나 기여했는지 나타내는 지도를 만든다. 원 논문은 이때 각 층에서 관련도의 총량을 보존하도록 설계하는 관점을 제시했다. [자료 1](https://journals.plos.org/plosone/article?id=10.1371%2Fjournal.pone.0130140)

여기서 gradient와 LRP를 같은 것으로 보면 안 된다. gradient는 입력을 아주 조금 바꿨을 때 출력이 얼마나 민감한지를 묻는 반면, LRP는 **이번 예측 점수에 어떤 특징이 기여했는가**를 분해하려 한다. 둘 다 색칠된 그림을 내놓을 수 있지만, 질문과 역전파 규칙이 다르다.

| 점검 대상 | 확인할 질문 | 놓치면 생기는 일 |
| --- | --- | --- |
| 모델 계층 | 모든 연산이 설명 라이브러리에서 인식되는가? | 지원되지 않은 계층이 다른 규칙으로 처리될 수 있다 |
| 역전파 규칙 | 층·연산별 규칙을 의도대로 적용했는가? | LRP라고 부르지만 실제로는 다른 attribution일 수 있다 |
| 목표 출력 | 어느 클래스·어느 로그릿을 설명하는가? | 타깃이 달라져도 열지도는 그럴듯해 보인다 |
| 수치 점검 | 관련도 보존·NaN·범위를 검사했는가? | 오류가 이미지 한 장에 가려진다 |

## 왜 ‘조용한 실패’가 특히 위험한가

코드가 예외를 내면 문제를 발견하기 쉽다. 더 위험한 경우는 결과가 정상 이미지처럼 나오는 경우다. 최신 비전 모델에는 residual 연결, 정규화, GELU, attention, 사용자 정의 모듈처럼 설명 도구가 별도로 다뤄야 할 연산이 많다. 작은 버전 차이나 래퍼 클래스 하나만으로도 규칙 매핑이 달라질 수 있다.

Transformer 계열에 LRP를 적용하려면 attention과 관련 연산을 어떻게 처리할지도 정의해야 한다. *AttnLRP*는 Transformer를 위한 attention-aware LRP를 제안하며, 기존 층별 규칙을 그대로 적용하는 것만으로는 충분하지 않음을 보여 준다. [자료 2](https://openreview.net/forum?id=emtXYlBrNF) 따라서 ResNet에서 통하던 설정을 ViT에 복사한 뒤 같은 의미의 설명이라고 간주하는 것은 위험하다.

XAI 연구 전반에서도 설명은 한 장의 시각화가 아니라 평가 대상이라는 견해가 강하다. Samek 등의 리뷰는 설명 방법의 이론적 토대, 비교 평가, 표준 사용 흐름에 설명을 포함하는 모범 사례를 함께 다룬다. [자료 3](https://arxiv.org/abs/2003.07631) 즉, 열지도의 미관이 아니라 입력 변형에 따른 일관성·모델 행동과의 연결·재현성을 확인해야 한다.

## 배포 전, 열지도를 테스트하는 방법

설명 기능을 제품이나 연구 보고서에 쓰기 전에는 다음처럼 작은 회귀 테스트를 둘 수 있다.

1. **지원 범위를 고정한다.** 모델의 모듈 트리를 출력해 활성화·정규화·attention·skip 연결까지 목록화하고, 각 항목이 어떤 설명 규칙을 쓰는지 명시한다. 미지원 모듈은 경고가 아니라 실패로 처리하는 편이 안전하다.
2. **기준 입력을 만든다.** 배경이 단순하고 정답 물체가 분명한 이미지 몇 장을 정한다. 객체를 가리거나 배경만 남겼을 때 관련도 중심이 합리적으로 이동하는지 비교한다.
3. **수치 검사를 자동화한다.** 설명값의 합과 목표 점수의 관계, NaN·Inf 여부, 부호와 범위를 기록한다. 선택한 LRP 변형의 보존 성질이 기대와 다르면 배포를 멈춘다.
4. **두 방법을 나란히 본다.** LRP와 gradient 계열 방법을 의도적으로 비교한다. 완전히 같아야 한다는 뜻은 아니지만, 모든 입력에서 지나치게 동일하면 폴백 또는 잘못된 훅을 의심할 단서가 된다.
5. **모델 변경과 함께 다시 검사한다.** 모델 체크포인트뿐 아니라 PyTorch, timm, 설명 라이브러리 버전도 설명 결과를 바꿀 수 있다. 모델 배포 CI에 설명 회귀 테스트를 넣는 이유다.

## 열지도는 증거의 시작점이다

XAI 결과는 모델이 ‘정말로’ 사람처럼 이유를 댄다는 증명이 아니다. 다만 데이터 누수, 배경 편향, 엉뚱한 단서 의존을 찾는 데 유용한 관측 도구가 될 수 있다. 예를 들어 새 분류기가 새의 몸이 아니라 워터마크나 배경색만 강조한다면, 그 결과는 설명 품질보다 먼저 데이터셋과 예측 자체를 점검하라는 신호다.

결론적으로 LRP를 사용할 때의 질문은 “예쁜 heatmap이 나왔는가?”가 아니라 **“이 heatmap을 만든 규칙이 무엇이고, 그 규칙이 이 모델에서 실제로 실행됐음을 어떻게 확인했는가?”**여야 한다. 해석 가능성은 버튼 하나가 아니라, 재현 가능한 검증 절차에서 나온다.

## 출처

- Medium 화두: Aray Karjauv, [What LRP is and why it fails quietly when interpreting vision models](https://medium.com/%40karray/what-lrp-is-and-why-it-fails-quietly-when-interpreting-vision-models-edc4dc9ddfe5), 2026년 11월 게시 확인.
- 자료 1: Bach et al., [On Pixel-Wise Explanations for Non-Linear Classifier Decisions by Layer-Wise Relevance Propagation](https://journals.plos.org/plosone/article?id=10.1371%2Fjournal.pone.0130140), *PLOS ONE*, 2015.
- 자료 2: Achtibat et al., [AttnLRP: Attention-Aware Layer-Wise Relevance Propagation for Transformers](https://openreview.net/forum?id=emtXYlBrNF), 2024.
- 자료 3: Samek et al., [Explaining Deep Neural Networks and Beyond: A Review of Methods and Applications](https://arxiv.org/abs/2003.07631), *Proceedings of the IEEE*, 2021.

이미지: 내장 imagegen으로 생성한 개념 일러스트. 실제 모델 내부 또는 실험 결과를 묘사하지 않는다. 생성 프롬프트: “Layer-wise Relevance Propagation(LRP)을 설명하는 비전 모델의 층과 입력 픽셀 열지도, 역방향 관련도 신호 및 조용한 구현 실패를 뜻하는 희미한 점선 경로. 글자·로고·워터마크 없음.”
$post$, true, 'ko')
ON CONFLICT (slug) DO UPDATE SET
  title = EXCLUDED.title,
  date = EXCLUDED.date,
  summary = EXCLUDED.summary,
  tags = EXCLUDED.tags,
  category = EXCLUDED.category,
  content = EXCLUDED.content,
  published = EXCLUDED.published,
  language = EXCLUDED.language;

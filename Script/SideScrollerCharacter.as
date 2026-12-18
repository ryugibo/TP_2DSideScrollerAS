// Copyright ryugibo. All Rights Reserved.

UCLASS(Abstract)
class ASideScrollerCharacter : APaperCharacter
{
	default Sprite.RelativeLocation = FVector(X = 5.0, Y = 0.0, Z = 21.8);

	default CapsuleComponent.CapsuleHalfHeight = 40.0f;
	default CapsuleComponent.CapsuleRadius = 30.0f;

	default CharacterMovement.GravityScale = 3.0f;
	default CharacterMovement.JumpZVelocity = 1100.0;
	default CharacterMovement.AirControl = 0.5f;
	default CharacterMovement.PlaneConstraintEnabled = true;
	default CharacterMovement.PlaneConstraintNormal = FVector(0.0, 1.0, 0.0);
	default CharacterMovement.bUseFlatBaseForFloorChecks = true;

	UPROPERTY(DefaultComponent, Attach = CollisionCylinder)
	USpringArmComponent SpringArm;
	default SpringArm.TargetArmLength = 700.0f;
	default SpringArm.SocketOffset = FVector(0.0, 0.0, 75.0);
	default SpringArm.bDoCollisionTest = false;
	default SpringArm.bEnableCameraLag = true;
	default SpringArm.bAbsoluteRotation = true;
	default SpringArm.RelativeRotation = FRotator(0.0, -90.0, 0.0);

	UPROPERTY(DefaultComponent, Attach = SpringArm)
	UPaperSpriteComponent Background;
	default Background.SetOnlyOwnerSee(true);
	default Background.RelativeLocation = FVector(X = 1500.0, Y = 0.0, Z = 0.);
	default Background.RelativeRotation = FRotator(Pitch = 0.0, Yaw = 90.0, Roll = 0.0);

	UPROPERTY(DefaultComponent, Attach = SpringArm)
	UCameraComponent Camera;
	default Camera.ProjectionMode = ECameraProjectionMode::Orthographic;
	default Camera.OrthoWidth = 800.0f;
	default Camera.AutoCalculateOrthoPlanes = false;
	default Camera.PostProcessSettings.AutoExposureMethod = EAutoExposureMethod::AEM_Manual;
	default Camera.PostProcessSettings.AutoExposureBias = 9.8f;

	UPROPERTY(Category = "Animation")
	UPaperFlipbook FlipbookIdle;
	UPROPERTY(Category = "Animation")
	UPaperFlipbook FlipbookRun;
	UPROPERTY(Category = "Animation")
	UPaperFlipbook FlipbookJumpRise;
	UPROPERTY(Category = "Animation")
	UPaperFlipbook FlipbookFall;

	UPROPERTY(Category = "Input")
	UInputMappingContext InputMappingContext;
	UPROPERTY(Category = "Input")
	UInputAction InputActionMove;
	UPROPERTY(Category = "Input")
	UInputAction InputActionJump;

	UFUNCTION(BlueprintOverride)
	void ControllerChanged(AController OldController, AController NewController)
	{
		UnbindInput(Cast<APlayerController>(OldController));
		BindInput(Cast<APlayerController>(NewController));
	}

	UFUNCTION(BlueprintOverride)
	void Tick(float DeltaSeconds)
	{
		UpdateAnimation();
	}

	void UnbindInput(APlayerController PlayerController)
	{
		if (!IsValid(PlayerController) || !PlayerController.IsLocalController())
		{
			return;
		}

		auto InputSubsystem = UEnhancedInputLocalPlayerSubsystem::Get(PlayerController);
		if (IsValid(InputSubsystem))
		{
			FModifyContextOptions Options = FModifyContextOptions();
			InputSubsystem.RemoveMappingContext(InputMappingContext, Options);
		}

		auto InputComponent = UEnhancedInputComponent::Get(PlayerController);
		if (IsValid(InputComponent))
		{
			InputComponent.ClearActionBindings();
		}
	}

	void BindInput(APlayerController PlayerController)
	{
		if (!IsValid(PlayerController) || !PlayerController.IsLocalController())
		{
			return;
		}

		auto InputSubsystem = UEnhancedInputLocalPlayerSubsystem::Get(PlayerController);
		if (IsValid(InputSubsystem))
		{
			FModifyContextOptions Options = FModifyContextOptions();
			InputSubsystem.AddMappingContext(InputMappingContext, 0, Options);
		}

		auto InputComponent = UEnhancedInputComponent::Get(PlayerController);
		if (IsValid(InputComponent))
		{
			InputComponent.BindAction(InputActionMove, ETriggerEvent::Triggered, FEnhancedInputActionHandlerDynamicSignature(this, n"OnTriggeredMove"));
			InputComponent.BindAction(InputActionJump, ETriggerEvent::Started, FEnhancedInputActionHandlerDynamicSignature(this, n"OnStartedJump"));
			InputComponent.BindAction(InputActionJump, ETriggerEvent::Completed, FEnhancedInputActionHandlerDynamicSignature(this, n"OnCompletedJump"));
		}
	}

	UFUNCTION()
	private void OnTriggeredMove(
		FInputActionValue ActionValue,
		float32 ElapsedTime,
		float32 TriggeredTime,
		const UInputAction SourceAction)
	{
		float32 Value = ActionValue.Axis1D;
		AddMovementInput(FVector(1.0, 0.0, 0.0), Value);
		SetControlRotation(Value);
	}

	UFUNCTION()
	private void OnStartedJump(
		FInputActionValue ActionValue,
		float32 ElapsedTime,
		float32 TriggeredTime,
		const UInputAction SourceAction)
	{
		Jump();
	}

	UFUNCTION()
	private void OnCompletedJump(
		FInputActionValue ActionValue,
		float32 ElapsedTime,
		float32 TriggeredTime,
		const UInputAction SourceAction)
	{
		StopJumping();
	}

	void UpdateAnimation()
	{
		UPaperFlipbook CurrentFlipbook = nullptr;

		FVector CurrentVelocity = GetVelocity();
		if (CharacterMovement.IsMovingOnGround())
		{
			if (Math::IsNearlyZero(CurrentVelocity.X))
			{
				CurrentFlipbook = FlipbookIdle;
			}
			else
			{
				CurrentFlipbook = FlipbookRun;
			}
		}
		else
		{
			if (CurrentVelocity.Z < 0)
			{
				CurrentFlipbook = FlipbookFall;
			}
			else
			{
				CurrentFlipbook = FlipbookJumpRise;
			}
		}
		Sprite.SetFlipbook(CurrentFlipbook);
	}

	void SetControlRotation(float32 Value)
	{
		FRotator CurrentRotation = Controller.GetControlRotation();
		if (Value < 0.0f)
		{
			CurrentRotation = FRotator(Yaw = 180.0, Roll = 0.0, Pitch = 0.0);
		}
		else if (Value > 0.0f)
		{
			CurrentRotation = FRotator::ZeroRotator;
		}
		Controller.SetControlRotation(CurrentRotation);
	}
}
